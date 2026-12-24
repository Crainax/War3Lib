"""Reclaim verified LanTest artifacts. Never track a deletion target outside the pool."""
import argparse
from collections import Counter
from datetime import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import time

POOL = Path("D:/War3LanTest/pool")
# 一级目录必须为项目名，禁止在 Reports 根目录平铺 <项目>-<特性> 目录，禁止存入超过 20 MB 的压缩包。
REPORTS = Path("F:/War3Data/Reports")
TICKET = re.compile(r"\d{19}-[a-f0-9]{32}\.json")
SESSION = re.compile(r"\d{8}-\d{6}-([AB])-[a-f0-9]{6}")
DAYS = {"PASS": 7, "SMOKE": 7, "FAIL": 30}
DAY = 86400
# Only these two runtime-extracted binaries were verified in private client PID folders.
PLUGIN_HASHES = {
    "jass.dll": "5684ecd07928a6ed7b4e941114d3bc463cbe03382d47e606ebdfb96449d9255a",
    "7z.dll": "db2897eeea65401ee1bd8feeebd0dbae8867a27ff4575f12b0b8a613444a5ef7",
}


class Protected(ValueError):
    """Known reasons that can be included in a maintenance report."""


def require(ok, reason):
    if not ok:
        raise Protected(reason)


def stamp(value):
    date = datetime.fromisoformat(value.replace("Z", "+00:00"))
    require(date.tzinfo is not None, "missing time zone")
    return date.timestamp()


def checked(path, root, directory=False):
    """Check every component, including the root, before reading or unlinking."""
    require(path.is_absolute() and path.is_relative_to(root) and ".." not in path.parts, "outside root")
    for part in (path, *path.parents):
        info = part.lstat()
        require(not stat.S_ISLNK(info.st_mode) and
                not getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT,
                "linked path")
        if part == path:
            data = info
    if directory:
        require(stat.S_ISDIR(data.st_mode), "expected directory")
    else:
        require(stat.S_ISREG(data.st_mode) and data.st_nlink == 1, "unexpected file")
    return data


def record(path, root):
    checked(path, root)
    obj = json.loads(path.read_text(encoding="utf-8-sig"))
    require(isinstance(obj, dict), "invalid record")
    return obj


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def evidence(pool, folder, active):
    match = SESSION.fullmatch(folder.name)
    require(match and folder.parent == pool / match[1] / "sessions", "wrong session path")
    checked(folder, pool, True)
    meta = record(folder / "session.json", pool)
    seat = match[1]
    require(meta.get("automated") is True and meta.get("autoJoin") is True and meta["environment"] == seat and
            Path(meta["session"]) == folder and Path(meta["gamePath"]) == pool / seat / "Game",
            "session mismatch")
    ticket = Path(meta["queueTicket"])
    require(ticket.parent == pool / "queue" and TICKET.fullmatch(ticket.name), "unknown ticket")
    q = record(ticket, pool)
    require(q["id"] == ticket.stem and q["environment"] == seat and
            q["runnerPid"] == meta["runnerPid"] and q["ownerId"] == meta["ownerId"] and
            type(q["runnerPid"]) is int and q["runnerPid"] > 0 and
            isinstance(meta["ownerId"], str) and meta["ownerId"].strip(), "owner mismatch")
    snapshot = Path(meta["mapSnapshot"])
    require(snapshot == Path(q["map"]) and snapshot.parent.parent == pool / "snapshots"
            and re.fullmatch("[0-9a-f]{32}", snapshot.parent.name)
            and snapshot.name.lower() in ("map.w3x", "map.w3m"), "snapshot mismatch")
    if active:
        require(q["state"] == "RUNNING" and not q.get("sessionPath") and
                q["runnerPid"] == os.getppid(), "not this runner")
    else:
        require(q["state"] == "FINISHED" and Path(q["sessionPath"]) == folder, "still in queue")
    cleanup = record(folder / "cleanup.json", pool)
    result = record(folder / "result.json", pool)
    require(cleanup.get("success") is True and not cleanup.get("errors") and
            cleanup["ownerId"] == meta["ownerId"] and result["status"] in DAYS,
            "incomplete cleanup or result")
    proof = record(folder / "map-cleanup.json", pool)
    game_map = Path(meta["gameMap"])
    require(proof.get("success") is True and Path(proof["map"]) == game_map and
            game_map.parent == pool / seat / "Game" / "Maps" / "Test" and game_map.stem == folder.name
            and game_map.suffix.lower() == snapshot.suffix.lower()
            and not os.path.lexists(game_map), "map not reclaimed")
    require(not os.path.lexists(folder / "cleanup-first-failure.json"), "prior cleanup failure")
    return meta, result, cleanup, q


def reclaim_frame(pool, reports, folder):
    capture = record(folder / "capture.json", pool)
    require(capture["keepRawFrame"] is False, "raw requested")
    image = Path(capture["preview"])
    require(image.parent.parent.name == "UI截图" and image.parent.parent.parent.parent == reports
            and image.name == folder.name + ".jpg", "unexpected JPEG path")
    frame = folder / "render.ppm"
    checked(image, reports)
    info = checked(frame, pool)
    require(capture["verified"] is True and sha(image) == capture["jpegSha256"] and
            sha(frame) == capture["rawSha256"], "capture changed")
    # The encoder decoded this exact JPEG before writing the receipt.
    checked(frame, pool)
    frame.unlink()
    return info.st_size


def reclaim_plugins(pool, meta, closed):
    size = 0
    base = pool / meta["environment"] / "Game" / "jass_plugin" / "alpha"
    for client in meta["clientProcesses"]:
        pid = client["pid"]
        require(type(pid) is int and pid > 0 and pid in meta["clientPids"], "unconfirmed client")
        begin = (int(client["creationUtcTicks"]) - 621355968000000000) / 1e7
        require(stamp(meta["startedUtc"]) <= begin <= closed, "invalid client times")
        for date in {datetime.fromtimestamp(t).date().isoformat() for t in (begin, closed)}:
            folder = base / date / str(pid)
            if not os.path.lexists(folder):
                continue
            checked(folder, pool, True)
            files = list(folder.iterdir())
            require({f.name for f in files} == PLUGIN_HASHES.keys(), "unrecognized plugin set")
            for f in files:
                info = checked(f, pool)
                created = getattr(info, "st_birthtime", info.st_ctime)
                require(begin <= created <= closed and begin <= info.st_mtime <= closed
                        and sha(f) == PLUGIN_HASHES[f.name], "unverified plugin")
            for f in files:
                info = checked(f, pool)
                f.unlink()
                size += info.st_size
            folder.rmdir()
    return size


SKIP = (OSError, ValueError, KeyError, TypeError, AttributeError, IndexError, OverflowError, RecursionError)


def complete(pool, folder, reports):
    """Called by Start-PoolTest only after publishing logs, with its environment lease."""
    meta, result, cleanup, _ = evidence(pool, folder, True)
    stats = {"status": result["status"], "rawBytes": 0, "pluginBytes": 0, "preserved": []}
    if result["status"] in ("PASS", "SMOKE") and not os.path.lexists(folder / ".keep"):
        require(result.get("logDirectory"), "logs not published")
        require(len(meta["clientProcesses"]) == len(meta["clientPids"]) == meta["clients"] > 0 and
                len(set(meta["clientPids"])) == meta["clients"], "incomplete client identity")
        if (folder / "render.ppm").exists():
            try:
                stats["rawBytes"] = reclaim_frame(pool, reports, folder)
            except SKIP as error:
                stats["preserved"].append("raw: " + str(error))
        try:
            stats["pluginBytes"] = reclaim_plugins(pool, meta, stamp(cleanup["utc"]))
        except SKIP as error:
            stats["preserved"].append("plugin: " + str(error))
    with (folder / "retention.json").open("x", encoding="utf-8") as f:
        json.dump(stats, f, ensure_ascii=False, indent=2)
    return stats

# A session may contain adapter evidence. Preserve unfamiliar root entries and
# all unclaimed folders. Only CloudScripts is an arbitrary tree of copied files.
ROOT_FILES = re.compile(
    r"(?:session|result|cleanup|map-cleanup|retention|capture|local-source|source-validation|"
    r"lua-guard-state|mouse-plan|focus)\.json|(?:context-|name-|mouse-|host-).+\.log|"
    r"(?:mouse|room|input|desktop)\.log|capture-installed|capture\.request|render\.ppm|"
    r"(?:mouse-before|map|ydhost)\.cfg|EverConfig\.renderer\.original|font-exit-config\.original"
)


def inventory(folder, pool, meta, cutoff, failed):
    files, directories = [], []
    log = Path(meta["clientLogDirectory"])
    relative = log.relative_to(Path(meta["gamePath"]))
    require(relative.parts and ".." not in relative.parts, "invalid logs")
    log_root = relative.parts[0]

    def walk(parent, kind=None):
        checked(parent, pool, True)
        for f in parent.iterdir():
            require(f.name != ".keep", "pinned")
            is_dir = f.is_dir()
            info = checked(f, pool, is_dir)
            if is_dir:
                if not kind:
                    require(f.name in ("client-logs", "CloudScripts", log_root), "extra directory")
                walk(f, kind or f.name)
                directories.append(f)
            else:
                if kind is None:
                    crash = failed and re.fullmatch(r"\d{4}-\d\d-\d\d \d\d\.\d\d\.\d\d Crash\.(dmp|txt)", f.name)
                    require(ROOT_FILES.fullmatch(f.name) or crash, "extra file")
                elif kind != "CloudScripts":
                    require(f.suffix.lower() in (".log", ".txt", ".dmp", ".json"), "extra log file")
                require(info.st_mtime <= cutoff, "recently changed")
                files.append((f, info))
    walk(folder)
    return files, directories


def remove_history(pool, folder, ticket, files, directories, expected):
    # Everything was validated before deletion. A newly added file prevents rmdir.
    require(not os.path.lexists(folder / ".keep"), "pinned")
    for f, before in files:
        current = checked(f, pool)
        require((before.st_ino, before.st_size, before.st_mtime_ns) ==
                (current.st_ino, current.st_size, current.st_mtime_ns), "changed since scan")
    require(record(ticket, pool) == expected, "ticket changed")
    require(not os.path.lexists(folder / ".keep"), "pinned")
    for f, _ in sorted(files, key=lambda pair: pair[0].name in
                       ("session.json", "cleanup.json", "map-cleanup.json", "result.json")):
        checked(f, pool)
        f.unlink()
    for d in directories:
        checked(d, pool, True)
        d.rmdir()
    checked(folder, pool, True)
    folder.rmdir()
    require(record(ticket, pool) == expected, "ticket changed")
    ticket.unlink()


def sweep(pool, apply, now=None):
    """Enumerate terminal tickets only. Never use a recorded path as an arbitrary target."""
    now = time.time() if now is None else now
    counts = Counter()
    preserved = Counter()
    byte_count = 0
    checked(pool / "queue", pool, True)
    for ticket in (pool / "queue").glob("*.json"):
        if not TICKET.fullmatch(ticket.name):
            continue
        try:
            q = record(ticket, pool)
            require(q["id"] == ticket.stem and isinstance(q.get("ownerId"), str)
                    and q["ownerId"].strip() and type(q.get("runnerPid")) is int
                    and q["runnerPid"] > 0, "invalid ticket")
            if q["state"] not in ("FINISHED", "DEFERRED", "CANCELLED"):
                counts["nonterminal"] += 1
                continue
            end = stamp(q["heartbeatUtc"])
            if now - end < 7 * DAY:
                counts["recent"] += 1
                continue
            info = checked(ticket, pool)
            require(info.st_mtime <= now - 7 * DAY, "ticket recently changed")
            size = info.st_size
            if not q.get("sessionPath"):
                require(q["state"] in ("DEFERRED", "CANCELLED") and not q.get("environment"),
                        "unresolved launch")
                snapshot = Path(q["map"])
                require(snapshot.parent.parent == pool / "snapshots" and
                        re.fullmatch("[0-9a-f]{32}", snapshot.parent.name) and
                        snapshot.name.lower() in ("map.w3x", "map.w3m") and
                        not os.path.lexists(snapshot.parent), "snapshot not cleared")
                if apply:
                    require(record(ticket, pool) == q, "ticket changed")
                    ticket.unlink()
                counts["standaloneTickets"] += 1
            else:
                require(q["state"] == "FINISHED" and q["environment"] in ("A", "B"), "invalid queue")
                seat = q["environment"]
                folder = Path(q["sessionPath"])
                require(folder.parent == pool / seat / "sessions", "foreign folder")
                if os.path.lexists(folder / ".keep"):
                    counts["pinned"] += 1
                    continue
                meta, result, cleanup, current = evidence(pool, folder, False)
                require(current == q and Path(meta["queueTicket"]) == ticket, "ambiguous ownership")
                require(not result.get("finalizationFailed"), "adapter finalization failed")
                require(result.get("logDirectory") or (folder / "client-logs").is_dir(),
                        "logs not published")
                status = result["status"]
                cutoff = now - DAYS[status] * DAY
                if max(end, stamp(cleanup["utc"])) > cutoff:
                    counts["recent"] += 1
                    continue
                snapshot = Path(meta["mapSnapshot"])
                require(not os.path.lexists(snapshot.parent), "snapshot not cleared")
                if (os.path.lexists(folder / "render.ppm") and os.path.lexists(folder / "capture.json") and
                        record(folder / "capture.json", pool).get("keepRawFrame") is True):
                    counts["pinned"] += 1
                    continue
                if status != "FAIL" and os.path.lexists(folder / "render.ppm"):
                    counts["unresolvedFrames"] += 1
                    continue
                files, directories = inventory(folder, pool, meta, cutoff, status == "FAIL")
                size += sum(info.st_size for _, info in files)
                if apply:
                    remove_history(pool, folder, ticket, files, directories, q)
                counts[status] += 1
            byte_count += size
        except SKIP as exc:
            # Report bounded reason counts, without dumping log content or process data.
            reason = {KeyError: "incomplete record", FileNotFoundError: "missing evidence",
                      ValueError: "invalid value"}.get(type(exc), type(exc).__name__)
            preserved[str(exc) if isinstance(exc, Protected) else reason] += 1
            counts["protectedOrChanged"] += 1
    return {"mode": "apply" if apply else "analyze", "bytes": byte_count, **counts,
            "protectedReasons": dict(preserved)}


def usage(root):
    """Read-only logical sizes for -Analyze. Never traverse junctions or symlinks."""
    checked(root, root, True)
    pending = [root]
    sizes = Counter()
    count = skipped = 0
    while pending:
        folder = pending.pop()
        try:
            with os.scandir(folder) as entries:
                for item in entries:
                    try:
                        info = item.stat(follow_symlinks=False)
                    except OSError:
                        skipped += 1
                        continue
                    if (stat.S_ISLNK(info.st_mode) or
                            getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT):
                        skipped += 1
                    elif stat.S_ISDIR(info.st_mode):
                        pending.append(Path(item.path))
                    elif stat.S_ISREG(info.st_mode):
                        rel = Path(item.path).relative_to(root).parts
                        if len(rel) == 1:
                            key = "(root)"
                        elif rel[0] == "pool":
                            depth = 3 if rel[1] in ("A", "B") else 2
                            key = "/".join(rel[:min(depth, len(rel) - 1)])
                        else:
                            key = rel[0]
                        sizes[key] += info.st_size
                        count += 1
        except OSError:
            skipped += 1
    return {"usedBytes": sum(sizes.values()), "fileCount": count, "skipped": skipped,
            "byDirectory": dict(sizes.most_common())}


def main():
    parser = argparse.ArgumentParser()
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--analyze", action="store_true")
    mode.add_argument("--apply", action="store_true")
    mode.add_argument("--complete", type=Path)
    args = parser.parse_args()
    checked(POOL, POOL, True)
    if args.complete:
        stats = complete(POOL, args.complete, REPORTS)
    else:
        stats = sweep(POOL, args.apply)
        if args.analyze:
            stats["usage"] = usage(POOL.parent)
    print(json.dumps(stats, ensure_ascii=False))


if __name__ == "__main__":
    main()
