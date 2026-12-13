# SPDX-License-Identifier: GPL-3.0-or-later
"""GanOS 27.0.0 Obsidian — Official .ganupd Update Package Engine.

Implements:
- Official naming convention validation:
    ganos-[mainver]_[minor]_[minor2]-[arch]-update.ganupd
  Supported architectures: x86_64, aarch64, i386.
- Cryptographic signature (OpenSSL Ed25519) & SHA-256 checksum verification.
- Safe recovery staging (/var/lib/ganos/updates/staged/) and GRUB one-shot
  trigger (--update-<file>) for GanOS Recovery.
- Atomic application with pre-update rollback backup & verification.
- Persistent update history (/var/lib/ganos/updates/history.json).
"""

from __future__ import annotations

import hashlib
import json
import os
import platform
import re
import shutil
import subprocess
import tarfile
import tempfile
from dataclasses import dataclass, asdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional, Tuple

SUPPORTED_ARCHES = ("x86_64", "aarch64", "i386")

GANUPD_FILENAME_RE = re.compile(
    r"^ganos-(?P<mainver>\d+)_(?P<minor>\d+)_(?P<minor2>\d+)"
    r"-(?P<arch>x86_64|aarch64|i386)-update\.ganupd$"
)

DEFAULT_PUBKEY_PATH = Path("/etc/ganos/keys/ganos-release.pub")
DEFAULT_STATE_DIR = Path("/var/lib/ganos/updates")
DEFAULT_GRUB_RECOVERY_CFG = Path("/boot/grub/ganos-recovery-cmd.cfg")
GITHUB_RELEASES_API = "https://api.github.com/repos/apimongkolmc/GanOS/releases"


@dataclass
class GanUpdNameInfo:
    filename: str
    mainver: int
    minor: int
    minor2: int
    arch: str

    @property
    def version_str(self) -> str:
        return f"{self.mainver}.{self.minor}.{self.minor2}"

    @property
    def version_tuple(self) -> Tuple[int, int, int]:
        return (self.mainver, self.minor, self.minor2)


@dataclass
class VerificationResult:
    valid: bool
    filename_ok: bool
    checksum_ok: bool
    signature_ok: bool
    arch_ok: bool
    sha256: str
    manifest: Dict[str, Any]
    errors: List[str]
    warnings: List[str]

    def to_dict(self) -> Dict[str, Any]:
        return asdict(self)


def normalize_arch(raw_arch: Optional[str] = None) -> str:
    """Normalize host architecture to official GanOS identifier."""
    m = (raw_arch or platform.machine()).lower()
    if m in ("x86_64", "amd64"):
        return "x86_64"
    if m in ("aarch64", "arm64"):
        return "aarch64"
    if m in ("i386", "i486", "i586", "i686"):
        return "i386"
    return m


def parse_ganupd_filename(filename: str) -> Optional[GanUpdNameInfo]:
    """Parse and strictly validate a .ganupd filename."""
    base = os.path.basename(filename)
    m = GANUPD_FILENAME_RE.match(base)
    if not m:
        return None
    return GanUpdNameInfo(
        filename=base,
        mainver=int(m.group("mainver")),
        minor=int(m.group("minor")),
        minor2=int(m.group("minor2")),
        arch=m.group("arch"),
    )


def format_ganupd_filename(mainver: int, minor: int, minor2: int, arch: str) -> str:
    """Format an official .ganupd filename."""
    if arch not in SUPPORTED_ARCHES:
        raise ValueError(f"Unsupported architecture '{arch}'. Expected one of {SUPPORTED_ARCHES}.")
    return f"ganos-{mainver}_{minor}_{minor2}-{arch}-update.ganupd"


def sha256_file(path: Path) -> str:
    """Compute SHA-256 hex digest of a file."""
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def parse_version_tuple(ver: str) -> Tuple[int, int, int]:
    """Extract (major, minor, patch) integers from a version string."""
    nums = re.findall(r"\d+", ver or "")
    parts = [int(n) for n in nums[:3]]
    while len(parts) < 3:
        parts.append(0)
    return (parts[0], parts[1], parts[2])


def _open_ganupd_tar(pkg_path: Path) -> tarfile.TarFile:
    """Open a .ganupd package archive (supports tar.gz, tar.xz, plain tar, or tar.zst)."""
    # First try native tarfile autodetect (gz, xz, bz2, uncompressed)
    try:
        return tarfile.open(pkg_path, "r:*")
    except tarfile.ReadError:
        pass
    # Fallback: zstd-compressed tar via zstd CLI into a temporary decompressed stream
    if shutil.which("zstd"):
        proc = subprocess.run(
            ["zstd", "-dc", str(pkg_path)],
            capture_output=True,
            check=False,
        )
        if proc.returncode == 0:
            import io
            return tarfile.open(fileobj=io.BytesIO(proc.stdout), mode="r:")
    raise tarfile.ReadError(f"Unable to open .ganupd archive: {pkg_path}")


def _verify_ed25519_openssl(manifest_bytes: bytes, sig_bytes: bytes, pubkey_path: Path) -> Tuple[bool, str]:
    """Verify Ed25519 signature of manifest.json using openssl pkeyutl."""
    if not pubkey_path.exists():
        return False, f"Release public key not found at {pubkey_path}"
    if not shutil.which("openssl"):
        return False, "openssl binary not found for signature verification"
    with tempfile.TemporaryDirectory(prefix="ganos-sig-") as tmp:
        tmp_p = Path(tmp)
        m_file = tmp_p / "manifest.json"
        s_file = tmp_p / "manifest.sig"
        m_file.write_bytes(manifest_bytes)
        s_file.write_bytes(sig_bytes)
        proc = subprocess.run(
            [
                "openssl",
                "pkeyutl",
                "-verify",
                "-pubin",
                "-inkey",
                str(pubkey_path),
                "-rawin",
                "-in",
                str(m_file),
                "-sigfile",
                str(s_file),
            ],
            capture_output=True,
            text=True,
            check=False,
        )
        if proc.returncode == 0:
            return True, "Valid Ed25519 signature"
        return False, (proc.stderr.strip() or proc.stdout.strip() or "Signature verification failed")


def verify_package(
    pkg_path: Path,
    expected_sha256: Optional[str] = None,
    pubkey_path: Path = DEFAULT_PUBKEY_PATH,
    target_arch: Optional[str] = None,
) -> VerificationResult:
    """Strictly verify a .ganupd package before staging or installation.

    Checks:
      1. Official filename convention & supported architecture.
      2. SHA-256 digest (against expected_sha256 or adjacent .sha256 sidecar).
      3. Archive integrity, manifest.json presence, and Ed25519 signature.
      4. Manifest version/arch consistency and per-file payload SHA-256 digests.
    """
    errors: List[str] = []
    warnings: List[str] = []
    manifest: Dict[str, Any] = {}

    pkg_path = Path(pkg_path)
    if not pkg_path.is_file():
        return VerificationResult(
            valid=False,
            filename_ok=False,
            checksum_ok=False,
            signature_ok=False,
            arch_ok=False,
            sha256="",
            manifest={},
            errors=[f"Update package not found: {pkg_path}"],
            warnings=[],
        )

    name_info = parse_ganupd_filename(pkg_path.name)
    filename_ok = name_info is not None
    if not filename_ok:
        errors.append(
            f"Filename '{pkg_path.name}' does not match required format "
            "'ganos-[mainver]_[minor]_[minor2]-[arch]-update.ganupd'."
        )

    host_arch = normalize_arch(target_arch)
    arch_ok = bool(name_info and name_info.arch == host_arch)
    if name_info and not arch_ok:
        errors.append(
            f"Architecture mismatch: package is for '{name_info.arch}', host is '{host_arch}'."
        )

    actual_sha256 = sha256_file(pkg_path)
    checksum_ok = True

    sidecar = Path(str(pkg_path) + ".sha256")
    if expected_sha256:
        if actual_sha256.lower() != expected_sha256.strip().lower():
            checksum_ok = False
            errors.append(
                f"SHA-256 mismatch: expected {expected_sha256[:16]}..., got {actual_sha256[:16]}..."
            )
    elif sidecar.is_file():
        sidecar_text = sidecar.read_text(encoding="utf-8", errors="replace").strip()
        expected_from_sidecar = sidecar_text.split()[0] if sidecar_text else ""
        if expected_from_sidecar and actual_sha256.lower() != expected_from_sidecar.lower():
            checksum_ok = False
            errors.append("SHA-256 mismatch against sidecar .sha256 file.")
    else:
        warnings.append("No external .sha256 sidecar supplied; relying on signed manifest payload hashes.")

    signature_ok = False
    try:
        with _open_ganupd_tar(pkg_path) as tf:
            names = {m.name.lstrip("./"): m for m in tf.getmembers()}
            if "manifest.json" not in names:
                errors.append("Package is missing manifest.json.")
            if "manifest.sig" not in names:
                errors.append("Package is missing manifest.sig (unsigned packages are rejected).")

            if "manifest.json" in names and "manifest.sig" in names:
                m_bytes = tf.extractfile(names["manifest.json"]).read()  # type: ignore[union-attr]
                s_bytes = tf.extractfile(names["manifest.sig"]).read()  # type: ignore[union-attr]
                sig_ok, sig_msg = _verify_ed25519_openssl(m_bytes, s_bytes, pubkey_path)
                signature_ok = sig_ok
                if not sig_ok:
                    errors.append(f"Signature verification failed: {sig_msg}")

                manifest = json.loads(m_bytes.decode("utf-8"))
                m_arch = manifest.get("arch", "")
                if name_info and m_arch != name_info.arch:
                    arch_ok = False
                    errors.append(
                        f"Manifest arch '{m_arch}' does not match filename arch '{name_info.arch}'."
                    )
                m_ver = manifest.get("version", "")
                if name_info and parse_version_tuple(m_ver) != name_info.version_tuple:
                    errors.append(
                        f"Manifest version '{m_ver}' does not match filename version '{name_info.version_str}'."
                    )

                # Verify every declared payload file hash and block path traversal
                declared_files: Dict[str, str] = manifest.get("files", {})
                for rel_target, expected_digest in declared_files.items():
                    clean_rel = rel_target.lstrip("/")
                    if ".." in Path(clean_rel).parts:
                        errors.append(f"Unsafe path traversal detected in manifest: {rel_target}")
                        continue
                    member_key = f"payload/{clean_rel}"
                    if member_key not in names:
                        errors.append(f"Declared payload file missing from archive: {member_key}")
                        continue
                    f_bytes = tf.extractfile(names[member_key]).read()  # type: ignore[union-attr]
                    got_digest = hashlib.sha256(f_bytes).hexdigest()
                    if got_digest.lower() != expected_digest.lower():
                        checksum_ok = False
                        errors.append(f"Payload file hash mismatch for {rel_target}")
    except Exception as exc:
        errors.append(f"Archive inspection failed: {exc}")

    valid = filename_ok and checksum_ok and signature_ok and arch_ok and len(errors) == 0
    return VerificationResult(
        valid=valid,
        filename_ok=filename_ok,
        checksum_ok=checksum_ok,
        signature_ok=signature_ok,
        arch_ok=arch_ok,
        sha256=actual_sha256,
        manifest=manifest,
        errors=errors,
        warnings=warnings,
    )


def load_history(state_dir: Path = DEFAULT_STATE_DIR) -> List[Dict[str, Any]]:
    """Load update history entries (newest first)."""
    hist_path = state_dir / "history.json"
    if not hist_path.exists():
        return []
    try:
        data = json.loads(hist_path.read_text(encoding="utf-8"))
        return data if isinstance(data, list) else []
    except Exception:
        return []


def append_history(entry: Dict[str, Any], state_dir: Path = DEFAULT_STATE_DIR) -> None:
    """Append an update event to persistent history.json safely."""
    state_dir.mkdir(parents=True, exist_ok=True)
    history = load_history(state_dir)
    entry.setdefault("timestamp", datetime.now(timezone.utc).isoformat())
    history.insert(0, entry)
    history = history[:100]
    tmp_path = state_dir / "history.json.tmp"
    tmp_path.write_text(json.dumps(history, indent=2) + "\n", encoding="utf-8")
    os.replace(tmp_path, state_dir / "history.json")


def stage_for_recovery(
    pkg_path: Path,
    pubkey_path: Path = DEFAULT_PUBKEY_PATH,
    state_dir: Path = DEFAULT_STATE_DIR,
    grub_cfg_path: Path = DEFAULT_GRUB_RECOVERY_CFG,
    set_grub_reboot: bool = True,
) -> Tuple[bool, str, Path]:
    """Verify and stage a .ganupd package for GanOS Recovery (--update-<file>)."""
    res = verify_package(pkg_path, pubkey_path=pubkey_path)
    if not res.valid:
        return False, "Refusing to stage unverified package: " + "; ".join(res.errors), Path()

    staged_dir = state_dir / "staged"
    staged_dir.mkdir(parents=True, exist_ok=True)
    staged_pkg = staged_dir / pkg_path.name
    if pkg_path.resolve() != staged_pkg.resolve():
        shutil.copy2(pkg_path, staged_pkg)

    meta = {
        "staged_file": str(staged_pkg),
        "filename": pkg_path.name,
        "sha256": res.sha256,
        "version": res.manifest.get("version", ""),
        "arch": res.manifest.get("arch", ""),
        "staged_at": datetime.now(timezone.utc).isoformat(),
        "recovery_arg": f"--update-{staged_pkg}",
    }
    (staged_dir / "pending.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")

    # Write GRUB one-shot recovery command config if /boot/grub is writable
    if grub_cfg_path.parent.exists():
        grub_cfg_path.write_text(
            f'# Auto-generated by GanOS Updater — cleared automatically after recovery\n'
            f'set ganos_recovery_update_arg="--update-{staged_pkg}"\n',
            encoding="utf-8",
        )

    if set_grub_reboot and shutil.which("grub-reboot"):
        subprocess.run(["grub-reboot", "ganos-recovery"], check=False)

    append_history(
        {
            "action": "staged",
            "status": "Verified & Staged",
            "package": pkg_path.name,
            "version": res.manifest.get("version", ""),
            "sha256": res.sha256[:16],
        },
        state_dir=state_dir,
    )
    return True, f"Staged verified update {pkg_path.name} with argument --update-{staged_pkg}", staged_pkg


def clear_recovery_trigger(
    state_dir: Path = DEFAULT_STATE_DIR,
    grub_cfg_path: Path = DEFAULT_GRUB_RECOVERY_CFG,
) -> None:
    """Clear one-shot recovery update trigger so next boot enters normal GanOS."""
    for p in (grub_cfg_path, state_dir / "staged" / "pending.json"):
        try:
            if p.exists():
                p.unlink()
        except OSError:
            pass


def apply_in_recovery(
    pkg_path: Path,
    root_dir: Path = Path("/"),
    pubkey_path: Path = DEFAULT_PUBKEY_PATH,
    state_dir: Path = DEFAULT_STATE_DIR,
    grub_cfg_path: Path = DEFAULT_GRUB_RECOVERY_CFG,
    progress_cb: Optional[Callable[[str], None]] = None,
) -> Tuple[bool, str]:
    """Verify, back up, apply, and verify a .ganupd update inside GanOS Recovery.

    On any error, automatically rolls back all modified files so the system
    remains bootable.
    """
    log = progress_cb or (lambda _msg: None)
    pkg_path = Path(pkg_path)
    root_dir = Path(root_dir)

    log(f"Verifying update package: {pkg_path.name}")
    res = verify_package(pkg_path, pubkey_path=pubkey_path)
    if not res.valid:
        msg = "Verification failed — update aborted: " + "; ".join(res.errors)
        append_history(
            {"action": "apply", "status": "Failed (Verification)", "package": pkg_path.name, "error": msg},
            state_dir=state_dir,
        )
        clear_recovery_trigger(state_dir, grub_cfg_path)
        return False, msg

    ts = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    rollback_dir = state_dir / "rollback" / ts
    rollback_files_dir = rollback_dir / "files"
    rollback_files_dir.mkdir(parents=True, exist_ok=True)
    created_files: List[str] = []
    backed_up_files: List[str] = []

    try:
        declared_files: Dict[str, str] = res.manifest.get("files", {})
        log(f"Creating rollback backup in {rollback_dir} ({len(declared_files)} target files)...")

        # Backup existing files before modifying anything
        for rel_target in declared_files:
            clean_rel = rel_target.lstrip("/")
            dest = root_dir / clean_rel
            if dest.exists() or dest.is_symlink():
                bkp = rollback_files_dir / clean_rel
                bkp.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(dest, bkp, follow_symlinks=False)
                backed_up_files.append(clean_rel)
            else:
                created_files.append(clean_rel)

        rollback_meta = {
            "timestamp": ts,
            "package": pkg_path.name,
            "target_version": res.manifest.get("version", ""),
            "backed_up_files": backed_up_files,
            "created_files": created_files,
        }
        (rollback_dir / "rollback.json").write_text(json.dumps(rollback_meta, indent=2) + "\n", encoding="utf-8")

        # Extract and atomically place each verified payload file
        log("Applying verified payload files...")
        with _open_ganupd_tar(pkg_path) as tf:
            for rel_target, expected_digest in declared_files.items():
                clean_rel = rel_target.lstrip("/")
                member = tf.getmember(f"payload/{clean_rel}")
                data = tf.extractfile(member).read()  # type: ignore[union-attr]
                dest = root_dir / clean_rel
                dest.parent.mkdir(parents=True, exist_ok=True)
                tmp_dest = dest.parent / f".{dest.name}.ganupd.tmp"
                tmp_dest.write_bytes(data)
                os.chmod(tmp_dest, member.mode & 0o7777)
                os.replace(tmp_dest, dest)
                # Post-write integrity check
                if sha256_file(dest).lower() != expected_digest.lower():
                    raise IOError(f"Post-write verification failed for {dest}")
                log(f"  [OK] /{clean_rel}")

        clear_recovery_trigger(state_dir, grub_cfg_path)
        append_history(
            {
                "action": "apply",
                "status": "Installed",
                "package": pkg_path.name,
                "version": res.manifest.get("version", ""),
                "sha256": res.sha256[:16],
                "rollback_id": ts,
            },
            state_dir=state_dir,
        )
        log(f"Update {res.manifest.get('version', '')} applied and verified successfully.")
        return True, f"Successfully installed {pkg_path.name} (rollback snapshot: {ts})"

    except Exception as exc:
        log(f"ERROR during update: {exc}. Rolling back automatically...")
        _perform_rollback(rollback_dir, root_dir)
        clear_recovery_trigger(state_dir, grub_cfg_path)
        append_history(
            {
                "action": "apply",
                "status": "Failed (Rolled Back)",
                "package": pkg_path.name,
                "error": str(exc),
                "rollback_id": ts,
            },
            state_dir=state_dir,
        )
        return False, f"Update failed and was safely rolled back: {exc}"


def _perform_rollback(rollback_dir: Path, root_dir: Path = Path("/")) -> Tuple[bool, str]:
    """Restore backed-up files and remove newly created files from a rollback snapshot."""
    meta_path = rollback_dir / "rollback.json"
    if not meta_path.exists():
        return False, f"Rollback metadata missing in {rollback_dir}"
    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    files_dir = rollback_dir / "files"

    for rel in meta.get("created_files", []):
        p = root_dir / rel.lstrip("/")
        if p.exists() or p.is_symlink():
            p.unlink()

    for rel in meta.get("backed_up_files", []):
        src = files_dir / rel.lstrip("/")
        dst = root_dir / rel.lstrip("/")
        if src.exists() or src.is_symlink():
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst, follow_symlinks=False)

    return True, f"Restored system files from rollback snapshot {meta.get('timestamp', rollback_dir.name)}"


def list_rollbacks(state_dir: Path = DEFAULT_STATE_DIR) -> List[Dict[str, Any]]:
    """List available rollback snapshots (newest first)."""
    rb_root = state_dir / "rollback"
    if not rb_root.exists():
        return []
    out: List[Dict[str, Any]] = []
    for d in sorted(rb_root.iterdir(), reverse=True):
        meta_p = d / "rollback.json"
        if d.is_dir() and meta_p.exists():
            try:
                m = json.loads(meta_p.read_text(encoding="utf-8"))
                m["path"] = str(d)
                out.append(m)
            except Exception:
                continue
    return out


def restore_rollback(rollback_id: str, root_dir: Path = Path("/"), state_dir: Path = DEFAULT_STATE_DIR) -> Tuple[bool, str]:
    """Restore a specific rollback snapshot by ID."""
    rb_dir = state_dir / "rollback" / rollback_id
    ok, msg = _perform_rollback(rb_dir, root_dir=root_dir)
    append_history(
        {"action": "rollback", "status": "Restored" if ok else "Failed", "rollback_id": rollback_id, "detail": msg},
        state_dir=state_dir,
    )
    return ok, msg
