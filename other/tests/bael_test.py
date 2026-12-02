import hashlib
import io
import json
import os
import pathlib
import platform as host
import shutil
import stat
import subprocess
import sys
import tarfile
import tempfile
import zipfile

RUNNER = pathlib.Path(sys.argv[1]).resolve()
COMMIT = "0123456789abcdef0123456789abcdef01234567"
PLATFORM = subprocess.check_output([str(RUNNER), "--platform"], text=True).strip()
EXPECTED = ("windows-x64-mingw" if sys.argv[2] == "1" else "windows-x64") if os.name == "nt" else (
	("macos" if sys.platform == "darwin" else "linux") + ("-arm64" if host.machine().lower() in ("aarch64", "arm64") else "-x64")
)
assert PLATFORM == EXPECTED, (PLATFORM, EXPECTED)

def manifest(files, commit=COMMIT, platform=PLATFORM):
	return f"format\t1\nplatform\t{platform}\ncommit\t{commit}\n\n" + "".join(
		f"{hashlib.sha256(data).hexdigest()}\t{len(data)}\t-\t{name}\n" for name, data in files.items()
	)

with tempfile.TemporaryDirectory() as temporary:
	base = pathlib.Path(temporary)
	root = base / "MintaVM root"
	root.mkdir()
	release = base / "release"
	release.mkdir()
	executable = root / ("minta.exe" if os.name == "nt" else "minta")
	shutil.copy2(RUNNER, executable)
	env = dict(os.environ, HL_TEST_RELEASE=str(release))
	hl_platform = "win64" if os.name == "nt" else "linux-arm64" if PLATFORM == "linux-arm64" else "linux-amd64"
	hl_manifest = manifest({executable.name: executable.read_bytes()}, platform=hl_platform).replace("\t-\t", "\texecutable\t")
	(root / ".minta-manifest").write_text(hl_manifest, encoding="utf-8", newline="\n")

	def run(*args, code=0, contains=None):
		result = subprocess.run([str(executable), *args], env=env, capture_output=True, text=True)
		assert result.returncode == code, (args, result.returncode, result.stdout, result.stderr)
		if contains:
			assert contains in result.stdout + result.stderr, (args, result.stdout, result.stderr)
		assert (root / ".minta-manifest").read_text() == hl_manifest
		return result

	def publish(files, commit=COMMIT, text=None, archive_files=None, bad_digest=None, symlink=False):
		name = f"bael-{PLATFORM}"
		package = release / (name + (".zip" if os.name == "nt" else ".tar.gz"))
		entries = files if archive_files is None else archive_files
		if os.name == "nt":
			with zipfile.ZipFile(package, "w") as archive:
				for path, data in entries.items():
					if symlink:
						member = zipfile.ZipInfo(path)
						member.create_system = 3
						member.external_attr = (stat.S_IFLNK | 0o777) << 16
						archive.writestr(member, data)
					else:
						archive.writestr(path, data)
		else:
			with tarfile.open(package, "w:gz", format=tarfile.USTAR_FORMAT) as archive:
				for path, data in entries.items():
					member = tarfile.TarInfo("./" + path)
					if symlink:
						member.type = tarfile.SYMTYPE
						member.linkname = "outside"
						archive.addfile(member)
					else:
						member.size = len(data)
						archive.addfile(member, io.BytesIO(data))
		metadata = release / (name + ".manifest")
		metadata.write_text(manifest(files, commit) if text is None else text, encoding="utf-8", newline="\n")
		assets = []
		for asset in (metadata, package):
			digest = hashlib.sha256(asset.read_bytes()).hexdigest()
			if bad_digest == asset.suffix or bad_digest == "both":
				digest = "0" * 64
			assets.append({"name": asset.name, "digest": "sha256:" + digest})
		(release / "release.json").write_text(json.dumps({"assets": assets}))

	print("CLI parsing and platform selection")
	for args in ((), ("bael",), ("bael", "unknown"), ("bael", "status", "extra"), ("bael", "remove", "--force")):
		run(*args, code=1, contains="usage")
	run("bael", "status", contains="not installed")
	run("bael", "update", code=1, contains="not installed")
	run("bael", "reinstall", code=1, contains="not installed")
	run("bael", "remove", code=1, contains="not installed")

	print("Install and repair")
	first = {"bael.hdll": b"Bael v1", "opengl.bael": b"renderer", "old.bael": b"obsolete"}
	publish(first)
	run("bael", "install")
	run("bael", "install", code=1, contains="already installed")
	run("bael", "update", contains="up to date")
	run("bael", "status", contains=COMMIT)
	for name, data in first.items():
		assert (root / name).read_bytes() == data
	(root / "opengl.bael").unlink()
	(root / "bael.hdll").write_bytes(b"corrupted")
	status = run("bael", "status").stdout
	assert "Missing: 1" in status and "Modified: 1" in status
	run("bael", "update")
	assert (root / "opengl.bael").read_bytes() == first["opengl.bael"]
	assert (root / "bael.hdll").read_bytes() == first["bael.hdll"]
	run("bael", "update", contains="up to date")
	run("bael", "reinstall", contains="reinstalled")
	assert (root / "bael.hdll").read_bytes() == first["bael.hdll"]

	if sys.platform != "darwin":
		print("MintaVM updater preserves Bael ownership")
		def publish_minta(files):
			name = f"minta-latest-{hl_platform}"
			metadata = release / (name + ".manifest")
			metadata.write_text(manifest(files, platform=hl_platform).replace(f"\t-\t{executable.name}\n", f"\texecutable\t{executable.name}\n"), newline="\n")
			package = release / (name + (".zip" if os.name == "nt" else ".tar.gz"))
			if os.name == "nt":
				with zipfile.ZipFile(package, "w") as archive:
					for path, data in files.items():
						archive.writestr("minta-build/bin/" + path, data)
			else:
				with tarfile.open(package, "w:gz", format=tarfile.USTAR_FORMAT) as archive:
					for path, data in files.items():
						member = tarfile.TarInfo("minta-build/bin/" + path if path == "minta" else "minta-build/lib/" + path)
						member.size = len(data)
						archive.addfile(member, io.BytesIO(data))
			(release / "release.json").write_text(json.dumps({"assets": [
				{"name": asset.name, "digest": "sha256:" + hashlib.sha256(asset.read_bytes()).hexdigest()}
				for asset in (metadata, package)
			]}))
		bael_state = (root / ".bael-manifest").read_bytes()
		publish_minta({executable.name: executable.read_bytes()})
		run("update", "--check")
		publish_minta({executable.name: executable.read_bytes(), "bael.hdll": b"MintaVM conflict"})
		run("update", "--check", code=1, contains="ownership conflict")
		assert (root / ".bael-manifest").read_bytes() == bael_state
		assert (root / "bael.hdll").read_bytes() == first["bael.hdll"]

	print("Update and obsolete file preservation")
	(root / "old.bael").write_bytes(b"user changes")
	second = {"bael.hdll": b"Bael v2", "vulkan.bael": b"new renderer"}
	publish(second, commit="a" * 40)
	run("bael", "update")
	assert (root / "old.bael").read_bytes() == b"user changes"
	assert not (root / "opengl.bael").exists()
	run("bael", "status", contains="a" * 40)
	run("bael", "update", contains="up to date")
	(root / "vulkan.bael").write_bytes(b"modified before reinstall")
	(root / "unmanaged.bael").write_bytes(b"user file")
	run("bael", "reinstall", contains="reinstalled")
	assert (root / "vulkan.bael").read_bytes() == second["vulkan.bael"]
	assert (root / "unmanaged.bael").read_bytes() == b"user file"

	print("Removal preserves modified and unmanaged files")
	(root / "vulkan.bael").write_bytes(b"user changes")
	(root / "custom.bael").write_bytes(b"unmanaged")
	run("bael", "remove", code=2, contains="manifest retained")
	assert not (root / "bael.hdll").exists()
	assert (root / ".bael-manifest").exists()
	assert (root / "vulkan.bael").read_bytes() == b"user changes"
	(root / "vulkan.bael").unlink()
	run("bael", "remove")
	assert not (root / ".bael-manifest").exists()
	assert (root / "custom.bael").read_bytes() == b"unmanaged"
	assert (root / "old.bael").read_bytes() == b"user changes"

	print("Ownership conflicts and invalid releases")
	for files in ({"bael.hdll": b"valid", executable.name: b"bad"}, {"bael.hdll": b"valid", "bin/" + executable.name: b"bad"}, {"bael.hdll": b"valid", ".minta-manifest": b"bad"}):
		publish(files)
		run("bael", "install", code=1, contains="conflict" if ".minta-manifest" not in files else "verification failed")
		assert not (root / "bael.hdll").exists()
	(root / "bael.hdll").write_bytes(b"unmanaged")
	publish({"bael.hdll": b"valid"})
	run("bael", "install", code=1)
	assert (root / "bael.hdll").read_bytes() == b"unmanaged"
	(root / "bael.hdll").unlink()
	for kwargs in ({"text": "invalid\n"}, {"bad_digest": ".manifest"}, {"bad_digest": ".zip" if os.name == "nt" else ".gz"},
				{"archive_files": {"../escape": b"bad"}}, {"symlink": True}, {"archive_files": {"bael.hdll": b"wrong"}}, {"text": manifest({"bael.hdll": b"valid"}, platform="wrong")},
				{"text": manifest({".bael-manifest": b"bad", "bael.hdll": b"valid"})}):
		publish({"bael.hdll": b"valid"}, **kwargs)
		run("bael", "install", code=1)
		assert not (root / ".bael-manifest").exists()
		assert not (root / "bael.hdll").exists()
		assert not (base / "escape").exists()
	for protected in ("bin/.bael-manifest", "bin/.minta-manifest", ".BAEL-manifest" if os.name == "nt" else ".bael-other"):
		publish({"bael.hdll": b"valid", protected: b"bad"})
		run("bael", "install", code=1)
		assert not (root / ".bael-manifest").exists()
	publish({"bael.hdll": b"valid"}, text=manifest({"../escape": b"bad"}))
	run("bael", "install", code=1)
	(root / ".bael-manifest").write_text("invalid\n")
	run("bael", "remove", code=1, contains="invalid installed manifest")

print("Bael lifecycle tests passed")
