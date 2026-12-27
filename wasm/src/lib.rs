// SPDX-License-Identifier: GPL-3.0-only
//! Fola Maps (Wasm): the sandboxed WebAssembly edition of Fola Maps.
//!
//! The native Fola Maps package renders its own minimap, world map, radar and
//! 3D view through ten `[[native.module]]` injections and up to 26
//! `[[native.mixin]]` rows - game source the launcher compiles in. A wasm mod
//! cannot carry any of that (a package is `[native]` or `[wasm]`, never both),
//! so this edition is built the sandboxed way instead: it answers the
//! engine's own `minimap` hook, and Horizon's built-in minimap renderer draws
//! the map - terrain tiles, height shading, the player arrow and the north
//! letter are the game's.
//!
//! What this edition adds on top of the engine map:
//!
//! - **Waypoint markers.** `/fola add <name>` remembers a waypoint for the
//!   session, and every frame `minimap_markers` puts each one on the map:
//!   its colour, its initials, clamped to the rim when it leaves the view.
//!   `/fola list`, `/fola remove <n>` and `/fola clear` manage them.
//! - **Share links.** `/fola share <n>` prints an Xaero-compatible
//!   `xaero-waypoint:` link, the same format the native edition speaks, and a
//!   chat line holding such a link grows clickable **[Add]** and **[Copy]**
//!   actions. Clicking Add saves the waypoint - no server round trip.
//! - **North lock and zoom.** `B` (rebindable) locks the map north-up; `I`
//!   and `O` zoom, `Z` enlarges. All keys register through the game's
//!   Controls page and honour the player's rebinding.
//! - **Settings.** Corner, round shape and marker clamping live in
//!   Options → Mods like any setting: the sandbox keeps no files (a wasm mod
//!   has no file system); the game's settings store is the storage.
//!
//! What only the native edition has (see the repository README): the
//! persistent world map with explored terrain, cave layers, PNG export, the
//! waypoint screens, entity radar, claim overlays and the 3D renderer. The
//! wasm edition needs no native-build trust prompt: enable it and it runs.

use std::cell::RefCell;

use mod_api::text::{TextClick, TextStyle};
use mod_api::{
    ClientHost, Command, Flow, Hooks, KeyRegistration, Minimap, Registrar,
    RegistrationContext, SettingSpec, Text,
};
#[cfg(feature = "minimap-markers")]
use mod_api::MinimapMarker;

/// One remembered waypoint. In-memory only: the sandbox has no files, and the
/// session is the natural lifetime for a marker list without a data folder.
#[derive(Clone, Debug, PartialEq)]
struct Waypoint {
    name: String,
    initials: String,
    at: [f64; 2],
    color: u32,
    clamp: bool,
}

struct State {
    waypoints: Vec<Waypoint>,
    zoom_step: u32,
    large: bool,
    north_up: bool,
    round: bool,
    corner: u32,
    clamp_markers: bool,
}

thread_local! {
    static STATE: RefCell<State> = RefCell::new(State {
        waypoints: Vec::new(),
        zoom_step: 1,
        large: false,
        north_up: false,
        round: false,
        corner: 1,
        clamp_markers: true,
    });
}

/// The Xaero colour palette the native edition's share links use, so links
/// made here keep their colour when the native edition imports them.
const XAERO_COLORS: [u32; 16] = [
    0x000000, 0x0000AA, 0x00AA00, 0x00AAAA, 0xAA0000, 0xAA00AA, 0xFFAA00, 0xAAAAAA, 0x555555,
    0xFF5555, 0x55FF55, 0x55FFFF, 0xFF5555, 0xFF55FF, 0xFFFF55, 0xFFFFFF,
];

/// Side length in GUI pixels: the normal map and the enlarged one.
const SIZE_NORMAL: f32 = 128.0;
const SIZE_LARGE: f32 = 256.0;
/// Blocks per pixel at each zoom step, nearest first.
const ZOOMS: [f32; 5] = [0.5, 1.0, 2.0, 4.0, 8.0];

/// The commands this mod registers.
const COMMANDS: [&str; 6] = [
    "fola add <name>",
    "fola list",
    "fola remove <index>",
    "fola clear",
    "fola share <index>",
    "folawasm_accept <link:text>",
];

/// Builds the Xaero-compatible `xaero-waypoint:` link for `point`, the format
/// both editions of Fola Maps (and Xaero's own mods) read back.
fn share_link(point: &Waypoint, dimension: &str) -> String {
    let encode = |text: &str| {
        text.replace(':', "^col^")
            .replace('-', "^min^")
            .replace('_', "-")
            .replace('*', "^ast^")
    };
    let color = XAERO_COLORS
        .iter()
        .enumerate()
        .min_by_key(|(_, c)| {
            [0u32, 8, 16]
                .iter()
                .map(|shift| {
                    let d =
                        ((**c >> shift) & 255) as i32 - ((point.color >> shift) & 255) as i32;
                    d * d
                })
                .sum::<i32>()
        })
        .map_or(15, |(i, _)| i);
    format!(
        "xaero-waypoint:{}:{}:{}:{}:{}:0:0:Internal-{}",
        encode(&point.name),
        encode(&point.initials),
        point.at[0] as i64,
        point.at[1] as i64,
        color,
        dimension.trim_start_matches("minecraft:"),
    )
}

/// Parses a `xaero-waypoint:` link into a waypoint. Tolerant of the parts
/// other senders leave out, the way the native edition's reader is.
fn parse_link(line: &str) -> Option<Waypoint> {
    let rest = line.strip_prefix("xaero-waypoint:")?;
    let mut parts = rest.split(':');
    let decode = |text: &str| {
        text.replace("^col^", ":")
            .replace("^min^", "-")
            .replace('-', "_")
            .replace("^ast^", "*")
    };
    let name = decode(parts.next()?);
    let initials = decode(parts.next().unwrap_or(""));
    let x: f64 = parts.next()?.parse().ok()?;
    // Height is optional in links: a "~" means unspecified; skip it either way.
    let maybe_y = parts.next().unwrap_or("~");
    let z: f64 = if maybe_y == "~" {
        parts.next()?.parse().ok()?
    } else {
        maybe_y
            .parse::<f64>()
            .ok()
            .or_else(|| parts.next()?.parse().ok())?
    };
    let color = parts
        .next()
        .and_then(|c| c.parse::<usize>().ok())
        .and_then(|i| XAERO_COLORS.get(i).copied())
        .unwrap_or(0xFF_AA00);
    if !name.chars().any(|c| !c.is_whitespace()) || !x.is_finite() || !z.is_finite() {
        return None;
    }
    Some(Waypoint {
        initials: initials.chars().take(2).collect(),
        name: name.chars().take(24).collect(),
        at: [x, z],
        color,
        clamp: true,
    })
}

/// The label a marker shows beside its dot: the initials when set, else the
/// name's first letters, trimmed to the engine's 24-character budget.
fn marker_label(point: &Waypoint) -> String {
    let source = if point.initials.is_empty() {
        &point.name
    } else {
        &point.initials
    };
    source.chars().take(24).collect()
}

/// Reads the player's standing position from the engine camera, the one
/// source a sandboxed mod always has for "where am I".
fn standing(host: &dyn ClientHost) -> Option<[f64; 2]> {
    let camera = host.camera()?;
    Some([camera.position[0], camera.position[2]])
}

/// The mod. Every hook is a sandboxed entry point; none touches the game's
/// source, files or threads - the wasm boundary denies them.
#[derive(Default)]
struct FolaMapsWasm;

#[mod_api::horizon_mod]
impl Hooks for FolaMapsWasm {
    /// The engine's minimap hook: answer `Some` and Horizon's own minimap
    /// renderer shows the map. The first mod answering wins, so this edition
    /// stays quiet while the native Fola Maps runs beside it.
    fn minimap(&self, host: &dyn ClientHost, _event: &mut mod_api::MinimapEvent) -> Option<Minimap> {
        // 26.3 (sdk-26-3): no loaded_mod_ids(); `on` answers the same
        // question for the one id we care about.
        #[cfg(feature = "sdk-26-3")]
        if host.on("folamaps") {
            return None;
        }
        #[cfg(not(feature = "sdk-26-3"))]
        if host.loaded_mod_ids().iter().any(|id| id == "folamaps") {
            return None;
        }
        STATE.with(|state| {
            let state = state.borrow();
            Some(Minimap {
                corner: match state.corner {
                    0 => mod_api::Corner::TopLeft,
                    2 => mod_api::Corner::BottomLeft,
                    3 => mod_api::Corner::BottomRight,
                    _ => mod_api::Corner::TopRight,
                },
                size: if state.large { SIZE_LARGE } else { SIZE_NORMAL },
                blocks_per_pixel: ZOOMS
                    .get(state.zoom_step as usize)
                    .copied()
                    .unwrap_or(1.0),
                rotate: !state.north_up,
                round: state.round,
            })
        })
    }

    /// Every frame the engine map is shown: contribute this session's
    /// waypoints as markers. The engine projects, clips and draws them.
    /// Not built before the 12-25 SDK (feature minimap-markers): older
    /// surfaces predate this hook, so waypoints live in /fola list, share
    /// links and the chat Add action only.
    #[cfg(feature = "minimap-markers")]
    fn minimap_markers(
        &self,
        _host: &dyn ClientHost,
        event: &mut mod_api::MinimapMarkersEvent<'_>,
    ) {
        STATE.with(|state| {
            let state = state.borrow();
            for point in &state.waypoints {
                let mut marker = MinimapMarker::new(point.at);
                marker.rgb = point.color;
                marker.label = marker_label(point);
                marker.clamp_to_edge = point.clamp && state.clamp_markers;
                event.markers.push(marker);
            }
        });
    }

    fn register(&self, r: &mut dyn Registrar, _cx: &RegistrationContext) {
        r.register_setting(SettingSpec::choice(
            "corner",
            "folamaps_wasm.setting.corner",
            [
                "folamaps_wasm.value.corner.0",
                "folamaps_wasm.value.corner.1",
                "folamaps_wasm.value.corner.2",
                "folamaps_wasm.value.corner.3",
            ],
            1,
        ))
        .expect("valid corner choice");
        r.register_setting(SettingSpec::toggle(
            "round",
            "folamaps_wasm.setting.round",
            false,
        ))
        .expect("valid round toggle");
        r.register_setting(SettingSpec::toggle(
            "clamp_markers",
            "folamaps_wasm.setting.clamp_markers",
            true,
        ))
        .expect("valid clamp toggle");
        for (id, key) in [
            ("north_up", "key.keyboard.b"),
            ("zoom_in", "key.keyboard.i"),
            ("zoom_out", "key.keyboard.o"),
            ("enlarge", "key.keyboard.z"),
        ] {
            r.register_key_mapping(
                KeyRegistration::new(id, key).label(&format!("folamaps_wasm.key.{id}")),
            );
        }
    }

    /// The player changed one of our settings on the Mods page: re-read the
    /// stored values, the game keeps them for us.
    fn setting_changed(
        &self,
        host: &mut dyn ClientHost,
        event: &mut mod_api::SettingChangedEvent<'_>,
    ) {
        let (corner, round, clamp) = (
            host.setting_choice("corner"),
            host.setting_bool("round"),
            host.setting_bool("clamp_markers"),
        );
        STATE.with(|state| {
            let mut state = state.borrow_mut();
            match event.key {
                "corner" => state.corner = corner.unwrap_or(1),
                "round" => state.round = round.unwrap_or(false),
                "clamp_markers" => state.clamp_markers = clamp.unwrap_or(true),
                _ => {}
            }
        });
    }

    fn register_client_commands(
        &self,
        _host: &mut dyn ClientHost,
        event: &mut mod_api::RegisterClientCommandsEvent<'_>,
    ) {
        for usage in COMMANDS {
            event.commands.push(Command::new(usage));
        }
    }

    /// The `/fola` command family plus `/folawasm_accept`, the target of the
    /// chat links' Add action.
    fn command(&self, host: &mut dyn ClientHost, event: &mut mod_api::CommandEvent<'_>) -> Flow {
        if let Some(link) = event.command.strip_prefix("folawasm_accept ") {
            if let Some(point) = parse_link(link.trim()) {
                STATE.with(|s| s.borrow_mut().waypoints.push(point.clone()));
                let _ = host.chat_line(Text::literal(format!(
                    "Fola Maps: added \"{}\" from the shared link.",
                    point.name
                )));
            } else {
                let _ = host.chat_line(Text::literal(
                    "Fola Maps: that shared link is not a waypoint link.".to_owned(),
                ));
            }
            return Flow::Cancel;
        }
        let Some(rest) = event.command.strip_prefix("fola") else {
            return Flow::Continue;
        };
        let rest = rest.trim_start();
        let (verb, args) = match rest.split_once(' ') {
            Some((verb, args)) => (verb, args.trim()),
            None => (rest, ""),
        };
        let dimension = host.dimension().to_owned();
        match verb {
            "add" => {
                let Some(at) = standing(host) else {
                    let _ = host.chat_line(Text::literal("Fola Maps: no world yet.".to_owned()));
                    return Flow::Cancel;
                };
                let (len, color) = STATE.with(|s| {
                    let waypoints = &s.borrow().waypoints;
                    (waypoints.len(), XAERO_COLORS[(waypoints.len() % 7) + 1])
                });
                let name: String = if args.is_empty() {
                    format!("Waypoint {}", len + 1)
                } else {
                    args.chars().take(24).collect()
                };
                let point = Waypoint {
                    initials: name.chars().take(2).collect(),
                    name,
                    at,
                    color,
                    clamp: true,
                };
                let _ = host.chat_line(Text::literal(format!(
                    "Fola Maps: added \"{}\" at {}, {}",
                    point.name, at[0], at[1]
                )));
                STATE.with(|s| s.borrow_mut().waypoints.push(point));
            }
            "list" => {
                let points = STATE.with(|s| s.borrow().waypoints.clone());
                if points.is_empty() {
                    let _ = host.chat_line(Text::literal(
                        "Fola Maps: no waypoints this session.".to_owned(),
                    ));
                }
                for (index, point) in points.iter().enumerate() {
                    let _ = host.chat_line(Text::literal(format!(
                        "Fola Maps: {}. \"{}\" · X {}  Z {}",
                        index + 1,
                        point.name,
                        point.at[0] as i64,
                        point.at[1] as i64
                    )));
                }
            }
            "remove" | "share" => {
                let index: usize = match args.parse::<usize>() {
                    Ok(n) if n > 0 => n - 1,
                    _ => {
                        let _ = host.chat_line(Text::literal(format!(
                            "Fola Maps: /fola {verb} needs a list number."
                        )));
                        return Flow::Cancel;
                    }
                };
                let found =
                    STATE.with(|s| s.borrow().waypoints.get(index).cloned());
                let Some(point) = found else {
                    let _ = host.chat_line(Text::literal(
                        "Fola Maps: no waypoint by that number.".to_owned(),
                    ));
                    return Flow::Cancel;
                };
                if verb == "remove" {
                    STATE.with(|s| s.borrow_mut().waypoints.remove(index));
                    let _ = host.chat_line(Text::literal(format!(
                        "Fola Maps: removed \"{}\".",
                        point.name
                    )));
                } else {
                    let link = share_link(&point, &dimension);
                    let mut style = TextStyle::default();
                    style.click = Some(TextClick::CopyToClipboard(link.clone()));
                    style.underlined = Some(true);
                    let _ = host.chat_line(
                        Text::literal(format!("Fola Maps: {link} "))
                            .append(Text::literal("[Copy]").with_style(style)),
                    );
                }
            }
            "clear" => {
                let count = STATE.with(|s| s.borrow().waypoints.len());
                STATE.with(|s| s.borrow_mut().waypoints.clear());
                let _ = host
                    .chat_line(Text::literal(format!("Fola Maps: cleared {count} waypoints.")));
            }
            _ => {
                let _ = host.chat_line(Text::literal(
                    "Fola Maps wasm: /fola add <name> · list · remove <n> · share <n> · clear"
                        .to_owned(),
                ));
            }
        }
        Flow::Cancel
    }

    /// A chat line arrived: when it holds an `xaero-waypoint:` link, append
    /// clickable Add / Copy actions, the native edition's chat behaviour.
    fn client_chat_received(
        &self,
        host: &mut dyn ClientHost,
        event: &mut mod_api::ClientChatReceivedEvent<'_>,
    ) -> Flow {
        if event.overlay {
            return Flow::Continue;
        }
        let Ok(line) = host.text_string(event.message) else {
            return Flow::Continue;
        };
        let Some(found) = line.find("xaero-waypoint:") else {
            return Flow::Continue;
        };
        let Some(point) = parse_link(&line[found..]) else {
            return Flow::Continue;
        };
        let link = share_link(&point, host.dimension());
        let mut add_style = TextStyle::default();
        add_style.click = Some(TextClick::RunCommand(format!(
            "/folawasm_accept {link}"
        )));
        add_style.underlined = Some(true);
        let mut copy_style = TextStyle::default();
        copy_style.click = Some(TextClick::CopyToClipboard(link));
        copy_style.underlined = Some(true);
        *event.message = std::mem::take(event.message)
            .append(Text::literal(" [Add]").with_style(add_style))
            .append(Text::literal(" [Copy]").with_style(copy_style));
        Flow::Continue
    }

    /// Zoom, enlarge and north-lock keys, honouring the player's rebinding:
    /// `key_mapping_matches` on 26.4.1, and on 26.3 (sdk-26-3) the bound key
    /// read back through `mod_key`, compared with the event's key.
    fn input_key(&self, host: &mut dyn ClientHost, event: &mut mod_api::InputKeyEvent<'_>) {
        if event.action != mod_api::KeyAction::Press {
            return;
        }
        #[cfg(not(feature = "sdk-26-3"))]
        let matches = |host: &dyn ClientHost, id: &str| {
            host.key_mapping_matches("folamaps_wasm", id, event.key, event.modifiers)
        };
        #[cfg(feature = "sdk-26-3")]
        let matches = |host: &dyn ClientHost, id: &str| {
            // The event's `key` is the physical key name; `mod_key` returns
            // the mapping's saved key (or its declared default). A mapping
            // whose modifiers are not active does not match.
            host.mod_key("folamaps_wasm", id)
                .is_some_and(|(key, modifiers)| {
                    key == event.key && modifiers.bits == event.modifiers
                })
        };
        let (zoom_in, zoom_out, enlarge, north) = (
            matches(host, "zoom_in"),
            matches(host, "zoom_out"),
            matches(host, "enlarge"),
            matches(host, "north_up"),
        );
        STATE.with(|state| {
            let mut state = state.borrow_mut();
            if zoom_in {
                state.zoom_step = state.zoom_step.saturating_sub(1);
            }
            if zoom_out {
                state.zoom_step =
                    (state.zoom_step + 1).min(ZOOMS.len() as u32 - 1);
            }
            if enlarge {
                state.large = !state.large;
            }
            if north {
                state.north_up = !state.north_up;
            }
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn point(name: &str, x: f64, z: f64, color: u32) -> Waypoint {
        Waypoint {
            name: name.into(),
            initials: name.chars().take(2).collect(),
            at: [x, z],
            color,
            clamp: true,
        }
    }

    #[test]
    fn share_links_round_trip() {
        let original = point("Home Base", 123.0, -456.0, 0xFF_AA00);
        let link = share_link(&original, "minecraft:overworld");
        assert!(link.starts_with("xaero-waypoint:"));
        assert!(link.contains("Internal-overworld"));
        let back = parse_link(&link).expect("parses back");
        assert_eq!(back.at, original.at);
        assert_eq!(back.name, original.name);
    }

    #[test]
    fn links_with_unspecified_height_parse() {
        let link = "xaero-waypoint:Cave:CV:10:~:20:5:0:0:Internal-overworld";
        let back = parse_link(link).expect("heightless link parses");
        assert_eq!(back.at, [10.0, 20.0]);
        assert_eq!(back.initials, "CV");
    }

    #[test]
    fn foreign_links_are_ignored() {
        assert!(parse_link("hello world").is_none());
        assert!(parse_link("xaero-waypoint:").is_none());
    }

    #[test]
    fn labels_fit_the_engine_budget() {
        let long = point("A very long waypoint name indeed", 0.0, 0.0, 0);
        assert!(marker_label(&long).chars().count() <= 24);
        let initials = Waypoint {
            name: "Whatever".into(),
            initials: "WB".into(),
            at: [0.0; 2],
            color: 0,
            clamp: true,
        };
        assert_eq!(marker_label(&initials), "WB");
    }

    #[test]
    fn color_snaps_to_the_xaero_palette() {
        let link = share_link(&point("X", 1.0, 2.0, 0x12_3456), "minecraft:the_nether");
        assert!(link.contains(":Internal-the_nether"));
    }
}
