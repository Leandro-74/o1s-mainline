# Pitfalls

Curated lessons and non-obvious hardware/bring-up gotchas on `o1s` (SM-G991B).

## DWC3 xHCI host hang behind USB 2.0 hubs
- **Symptom:** High-speed USB 2.0 hubs enumerate (`usb 1-1`), but addressing a downstream full-speed HID device (`usb 1-1.1`) stalls for 10 seconds and kills the host controller (`xHCI host not responding to stop endpoint command`, `HC died; cleaning up`).
- **Cause:** Missing stock Exynos 2100 DWC3 `snps,quirk-frame-length-adjustment = <0x20>` (plus `u1u2_exitfail`, `ux_exit_in_px`, and `elastic_buf_mode` quirks) in `usb@10e00000`, causing microframe timing drift on HS-to-FS split transactions.
- **Prevention:** Keep the stock DWC3 quirks in `kernel/dts/exynos2100-o1s.dts` and verify `snps,quirk-frame-length-adjustment` is present in the compiled DTB via `tools/build.sh`.

## Superseded scanout flips must not fire their completion event early
- **Symptom:** Whole-screen black strobing when a frequently-repainting window forces recomposites (also bottom-half flicker during window drags).
- **Cause:** Firing a pending flip's completion event for a buffer that was never displayed corrupts mutter's buffer-age damage tracking.
- **Prevention:** Queue superseding flips to apply at pending-flip completion (upstream `522fe41`, see `docs/UPSTREAM.md` 3.1); only complete an event when its buffer is actually programmed, or at drop/disable as a last resort.

## Frequency transitions corrupt userspace on Exynos 2100
- **Symptom:** JVM fatals and `gnome-shell` segfaults under dynamic cpufreq governors, even with one-OPP-step ramping; the same fixed frequencies are stable.
- **Cause:** Upstream finding (2026-12-10): ACPM DVFS transitions themselves are the hazard on this SoC; root cause not yet isolated.
- **Prevention:** Ship fixed frequencies via the `userspace` governor (`live_dvfs`, module-loaded, never built-in); do not enable `ondemand`/`schedutil` until transitions are proven safe. See `docs/UPSTREAM.md` 3.7.

## Drivers copied by `build.sh` silently override the intree patch
- **Symptom:** A driver fix applied only inside `kernel/patches/0100-t2s-intree.patch` has no effect on the built kernel.
- **Cause:** `tools/build.sh` copies several `kernel/drivers/**` files into the tree after applying patches; the copies win.
- **Prevention:** Edit the `kernel/drivers/` copy (or remove the copy step for that file) and rebuild; upstream's cpufreq step-worker variant is dead code for exactly this reason (`docs/UPSTREAM.md` 3.7).

## `serial-getty@ttyGS0` blocks DWC3 `device` to `host` role switch
- **Symptom:** Writing `host` to `/sys/class/usb_role/10e00000.usb-role-switch/role` hangs `__dwc3_set_mode` inside `gserial_free_port`.
- **Cause:** `serial-getty@ttyGS0.service` holds `/dev/ttyGS0` open, preventing `dwc3_gadget_exit` from tearing down `g_cdc`.
- **Prevention:** Always stop `serial-getty@ttyGS0.service` before switching USB role from `device` to `host`.
