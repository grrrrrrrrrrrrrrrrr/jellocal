//! The installer's entry in Windows' list of installed apps (assets/windows/installer.nsi), which
//! shows the version installed. Jellocal updates itself without the installer, so once an update
//! has started, the entry is brought up to date with it.

use std::path::Path;

use windows_registry::CURRENT_USER;

/// Where the installer records the install, as installer.nsi names it.
const KEY: &str = r"Software\Microsoft\Windows\CurrentVersion\Uninstall\Jellocal";

/// Records `version` as the installed one, if the installer put Jellocal in `dir`.
///
/// `dir` is the folder holding the running executable. A copy unpacked from the ZIP, or installed
/// somewhere else, leaves the entry alone.
pub fn refresh(dir: &Path, version: &str) {
    // Opened only if it's there: a ZIP install has no entry to make.
    let Ok(key) = CURRENT_USER.options().read().write().open(KEY) else {
        return;
    };
    let Ok(location) = key.get_string("InstallLocation") else {
        return;
    };
    // Both as the file system names them: `dir` comes canonicalized, `\\?\` prefix and all.
    let ours = Path::new(&location)
        .canonicalize()
        .is_ok_and(|l| dir.canonicalize().is_ok_and(|d| d == l));
    if ours
        && key.get_string("DisplayVersion").ok().as_deref() != Some(version)
        && let Err(e) = key.set_string("DisplayVersion", version)
    {
        eprintln!("jellocal: recording the installed version failed: {e}");
    }
}
