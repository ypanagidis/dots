# Display calibration

Both monitors are calibrated in their own on-screen menus (OSD), not in software. Hyprland passes pixels straight through. Both end up at about 250 cd/m², D65 white and a flat ~2.1–2.2 gamma, with native wide-gamut colour. Measured with a Datacolor SpyderExpress and ArgyllCMS 3.5.0.

# DP-1: ASUS ROG Strix XG27JCG

Measured on 2026-11-13.

## OSD settings

Reset All first, then change only these:

| Setting | Value | Notes |
|---|---|---|
| GameVisual | Racing | factory default |
| Display Color Space | DCI-P3 | Wide Gamut is the factory default |
| Gamma | 2.0 | measures 2.12 |
| Contrast | 80 | factory; 252/255 stays distinct, so it doesn't clip |
| Color Temp | User, R94 G93 B91 | trimmed to D65 in DCI-P3 mode |
| Brightness | 78 | gives 251 cd/m², matching the MacBook Pro's 249 |
| VividPixel | 50 | neutral; 0 blurs |
| Variable OD | 0 | the factory 10 overshoots and leaves halos on dark UI |
| Overclocking | on | for 180 Hz; Reset All turns it off |

Everything else stays at factory: Shadow Boost, ELMB, Dynamic Dimming, ASCR and Blue Light Filter are all off.

## Measured result

| | Factory | Calibrated |
|---|---|---|
| White | 60 cd/m², 7190 K, bluish | 251 cd/m², 6475 K, neutral |
| Gamma | 2.34 | 2.12, flat |
| Contrast | 1063:1 | 940:1 |
| Accuracy as a P3 display | 3.0 ΔE avg | 1.1 ΔE avg |

The OSD labels are off on this panel:
- **Gamma:** "2.2" measures 2.34, "2.0" measures 2.12, and "1.8" measures 1.93.
- **Colour temperature:** the "6500K" preset measures about 7300 K.
- **RGB gains:** they apply differently in each colour space. The gains that give D65 in sRGB mode (R99 G97 B88) give 5880 K in DCI-P3 mode, so re-trim them after switching colour space.

## Hyprland side

`dots/.config/hypr/monitors.lua` sets DP-1 to `cm = "srgb"` with `sdr_eotf` at its default. `render.cm_sdr_eotf` in `hyprland.lua` also stays at its default. Source and output curves match, so Hyprland converts nothing. Apps' sRGB colours reach the P3 panel unmapped, so they look more saturated than intended, by about 3.6 ΔE. That's deliberate.

Rejected, after measuring and comparing by eye:
- **ICC profile:** Hyprland 0.57's ICC path clamps colours to sRGB. Its 33³ LUT is indexed in linear light, so everything below about 20% grey shares one cell and near-black gets crushed.
- **sRGB colour space:** it's accurate (1.1 ΔE), but it looks flat next to P3.
- **`sdr_eotf = "gamma22"`:** this adds the sRGB curve's lifted shadows (the Mac look). It made GitHub dark's background look grey; the panel's own ~2.1 curve looks better.
- **`cm = "dp3"`:** this maps sRGB into P3 correctly, and it looked worse by eye.

Hyprland 0.57 bug: `sdr_eotf` and `vrr` aren't compared when monitor rules are reloaded. Changing only those and reloading does nothing. Change `cm` too (for example to `dp3` and back, with two reloads) to force the rule to apply.

# DP-2: Alienware AW2725Q (27" 4K QD-OLED)

Measured on 2026-12-02.

## OSD settings

| Setting | Value | Notes |
|---|---|---|
| Preset Mode | Standard | factory default |
| Brightness | 91 | gives 247 cd/m², matching DP-1; about 2 cd/m² per step |
| Contrast | 75 | factory |

Everything else stays at factory: Dark Stabilizer 0, Sharpness 50, Input Color Format RGB.

## Measured result

| | Standard, brightness 91 |
|---|---|
| White | 247 cd/m², 6531 K, neutral (a* +0.5, b* −0.6) |
| Black | 0 cd/m² (OLED) |
| Gamma | 2.19, flat; every grey step within 0.8 L* of gamma 2.2, tint ≤ 0.8 |
| Gamut | native, 99% P3 |
| Accuracy | 1.2 ΔE avg as a P3/2.2 display; sRGB colours show about 4.2 ΔE more saturated, as on DP-1 |

The other modes, measured at brightness 100:

| Mode | White | Gamma | Notes |
|---|---|---|---|
| Creator → sRGB, gamma 2.2 | 229 cd/m², 6436 K, neutral | 2.35 | Factory-calibrated, accurate sRGB colours (0.8 ΔE), but mid greys are 2–3 L* too dark |
| Creator → sRGB, gamma 2.0 | 234 cd/m², green tint (a* −1.7, b* +1.7) | 2.11 | Only the 2.2 setting is factory-calibrated |
| Creator → DCI-P3 | — | ~2.5 | Cinema target (D63 white, gamma 2.6 slider); shadows crush |

Creator has no RGB gains. Setting gains over DDC switches the monitor to a User preset, so white can't be trimmed in Creator. Custom Color has gains, offset and 6-axis hue/saturation, but it uses the native gamut.

## Measuring this OLED

The Spyder's own OLED type (`-y o`) reads QD-OLED white about 7 ΔE magenta. Measure with the General type (`-y l`) plus `ccmx/aw2725q.ccmx` in the study folder. That correction is fitted to the Dell's factory-calibrated Creator → sRGB mode (its W, R, G, B, C, M, Y patches; `mkref.py` builds the reference). Verified afterwards: that mode reads 6505 K, tint 0, and sRGB primaries within 0.002. `measure.sh` applies both automatically for DP-2, and it adds a black surround (`-F`) so the OLED's brightness limiter sees the same load on every run.

Argyll 3.5.0 needs a patch for the Spyder 2024's OLED and Mini-LED types (its calibration table is sized for the Spyder X2's five types). `nix/modules/media/default.nix` carries it. The General type doesn't need it.

# Re-checking

The tools are in `~/.local/share/icc/xg27jcg-study/` (outside the repo), with every run and its OSD settings in `runs/`.

1. Plug in the Spyder; `spotread -?` should list "Datacolor Spyder 2024".
2. Hang the sensor in the centre of the screen. Hyprland opens Argyll's test window on the focused monitor, and `measure.sh` focuses the right one.
3. Make sure Hyprland is in pass-through, which is the normal config.
4. Measure and compare against the final run:
   ```sh
   ~/.local/share/icc/xg27jcg-study/measure.sh recheck "notes"           # DP-1
   MON=DP-2 ~/.local/share/icc/xg27jcg-study/measure.sh recheck "notes"  # DP-2
   python3 -I ~/.local/share/icc/xg27jcg-study/analyze.py 10-p3-d65-final recheck  # DP-2: aw-09-standard-b91
   ```
   Each measurement takes about a minute.
5. On DP-1, if white has drifted, re-trim the User gains while watching live readings:
   ```sh
   dispcal -v -d1 -yb -t6500 -b250 -P0.5,0.5,2 adjust
   ```
   In its menu, choose 2, then 3, then 8 to exit. Never choose 7: on Wayland it can't apply the curves it would create.

The system side lives in the Nix config:
- `nix/modules/media/default.nix` overrides ArgyllCMS to 3.5.0, because 3.4.1 reads this sensor as XYZ 1,1,1.
- `nix/configuration.nix` adds a udev rule so the sensor works without root.
