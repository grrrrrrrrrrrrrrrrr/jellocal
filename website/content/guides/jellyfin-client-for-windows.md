---
title: Jellyfin client for Windows | Jellocal
heading: A Jellyfin client for Windows
description: Jellocal is a free, open-source Jellyfin desktop client for Windows on x86_64. Plays MKV, AV1 and HDR directly and downloads for offline viewing.
summary: Download, what plays directly, HDR, and where your data lives.
platform: Windows
updated: '2026-12-13'
order: 3
---

Jellocal runs on Windows on x86_64.

## Install

Download the installer, `jellocal-<version>-x86_64-pc-windows-msvc-setup.exe`, from the
[latest release](https://github.com/mattsverse/jellocal/releases/latest), check it against the
release's `SHA256SUMS`, and run it. It installs for you only, by default into
`%LOCALAPPDATA%\Programs\Jellocal`, without asking for administrator rights, and adds Jellocal to
the Start menu, with a desktop shortcut if you want one. Run it with `/S` to install silently.

The installer isn't code-signed yet, so SmartScreen may warn before it runs: choose *More info*,
then *Run anyway*.

Releases up to 0.6.0 have no installer. For those, unzip
`jellocal-<version>-x86_64-pc-windows-msvc.zip` and run `jellocal.exe` inside.

Either way, release builds update themselves.

## What plays directly

Jellocal plays through GStreamer, which comes with the app, so there's nothing
else to install. It plays what Jellyfin libraries usually hold as it is: MKV, MP4, WebM and
other containers, with H.264, HEVC, AV1 or VP9 video and AAC, Opus, DTS, TrueHD or other audio.
Your server converts anything else to MKV while you watch.

## HDR

HDR10, HDR10+, HLG and Dolby Vision with an HDR10, HLG or SDR base layer (profile 7 included)
play as they are, tone-mapped to your display. Only Dolby Vision profile 5, which has no such
base layer, is converted by the server.

On a display with HDR headroom, Settings → Playback → *Show HDR at full brightness* lets
highlights go brighter than the interface's white. It uses a little more power, so it's off by
default, and it applies the next time Jellocal starts.

## Speed and audio tracks

Playback speed goes from 0.5× to 2× and keeps the pitch. Jellocal switches between a file's audio
tracks itself, so a download that keeps every track can switch between them offline.

## Game controllers

Xbox, PlayStation, Switch Pro and other controllers work while Jellocal's window is in front.

## Where your data lives

Downloads, settings and sign-ins are in `%APPDATA%\jellocal`. Your access token is stored in
Credential Manager.

## Uninstall

If you used the installer, uninstall Jellocal from Settings → Apps. If you unzipped a release,
delete `jellocal.exe` and the files that came with it from where you unzipped it.

Either way, your downloads, settings and sign-ins stay, so a reinstall picks up where you left
off. To remove them too, start before you uninstall: remove each download on the Downloads page,
which deletes its files wherever you keep downloads, and sign out of each server, which deletes
its token from Credential Manager. After uninstalling, delete `%APPDATA%\jellocal`.

## Updates

Release builds check GitHub every six hours, or when you ask in Settings → Updates. An update is
checked against the release's `SHA256SUMS` before it replaces the app.
