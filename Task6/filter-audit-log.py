#!/usr/bin/env python3
import argparse
import json
from datetime import datetime
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional


def containers(event: Dict[str, Any]) -> Iterable[Dict[str, Any]]:
    spec = event.get("requestObject", {}).get("spec", {})
    for key in ("containers", "initContainers", "ephemeralContainers"):
        for item in spec.get(key, []) or []:
            yield item


def is_privileged_pod(event: Dict[str, Any]) -> bool:
    if event.get("objectRef", {}).get("resource") != "pods":
        return False
    if event.get("verb") not in {"create", "update", "patch"}:
        return False
    return any(c.get("securityContext", {}).get("privileged") is True for c in containers(event))


def is_secret_read(event: Dict[str, Any]) -> bool:
    obj = event.get("objectRef", {})
    return obj.get("resource") == "secrets" and event.get("verb") == "get"


def is_exec(event: Dict[str, Any]) -> bool:
    obj = event.get("objectRef", {})
    return obj.get("resource") == "pods" and obj.get("subresource") == "exec" and event.get("verb") in {"create", "get"}


def is_cluster_admin_binding(event: Dict[str, Any]) -> bool:
    obj = event.get("objectRef", {})
    if obj.get("resource") not in {"rolebindings", "clusterrolebindings"}:
        return False
    if event.get("verb") not in {"create", "update", "patch"}:
        return False
    role_ref = event.get("requestObject", {}).get("roleRef", {})
    return role_ref.get("kind") == "ClusterRole" and role_ref.get("name") == "cluster-admin"


def is_audit_policy_change(event: Dict[str, Any]) -> bool:
    text = json.dumps(event, ensure_ascii=False).lower()
    return "audit-policy" in text and event.get("verb") in {"create", "update", "patch", "delete"}


def reason(event: Dict[str, Any]) -> str:
    checks = [
        (is_secret_read, "secret read"),
        (is_privileged_pod, "privileged pod"),
        (is_exec, "pods/exec"),
        (is_cluster_admin_binding, "cluster-admin binding"),
        (is_audit_policy_change, "audit policy change"),
    ]
    return ", ".join(label for check, label in checks if check(event))


def suspicious(event: Dict[str, Any]) -> bool:
    return bool(reason(event))


def parse_timestamp(value: str) -> datetime:
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def event_timestamp(event: Dict[str, Any]) -> Optional[datetime]:
    for key in ("requestReceivedTimestamp", "stageTimestamp"):
        value = event.get(key)
        if isinstance(value, str):
            return parse_timestamp(value)
    return None


def final_stage(event: Dict[str, Any]) -> bool:
    return event.get("stage") in {None, "ResponseComplete"}


def read_json_lines(path: Path, content: str) -> List[Dict[str, Any]]:
    result: List[Dict[str, Any]] = []
    for line_no, line in enumerate(content.splitlines(), start=1):
        line = line.strip()
        if not line:
            continue
        try:
            event = json.loads(line)
        except json.JSONDecodeError as exc:
            raise SystemExit(f"{path}:{line_no}: invalid JSON: {exc}") from exc
        if not isinstance(event, dict):
            raise SystemExit(f"{path}:{line_no}: expected audit event object")
        result.append(event)
    return result


def read_events(path: Path) -> List[Dict[str, Any]]:
    content = path.read_text(encoding="utf-8").strip()
    if not content:
        return []

    try:
        payload = json.loads(content)
    except json.JSONDecodeError:
        return read_json_lines(path, content)

    if isinstance(payload, list):
        if not all(isinstance(item, dict) for item in payload):
            raise SystemExit(f"{path}: expected a JSON array of audit event objects")
        return payload
    if isinstance(payload, dict):
        return [payload]
    raise SystemExit(f"{path}: expected audit event object, JSON array, or JSONL stream")


def read_audit_log(path: Path, since: Optional[datetime] = None) -> List[Dict[str, Any]]:
    result: List[Dict[str, Any]] = []
    for event in read_events(path):
        if since is not None:
            timestamp = event_timestamp(event)
            if timestamp is None or timestamp < since:
                continue
        if final_stage(event) and suspicious(event):
            event["filterReason"] = reason(event)
            result.append(event)
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description="Filter suspicious Kubernetes audit events")
    parser.add_argument("audit_log", type=Path, help="Path to audit.log JSONL file or JSON extract")
    parser.add_argument("-o", "--output", type=Path, help="Output JSON file")
    parser.add_argument("--since", help="Only include events at or after this RFC3339 timestamp")
    args = parser.parse_args()

    since = parse_timestamp(args.since) if args.since else None
    events = read_audit_log(args.audit_log, since=since)
    payload = json.dumps(events, ensure_ascii=False, indent=2)
    if args.output:
        args.output.write_text(payload + "\n", encoding="utf-8")
    else:
        print(payload)


if __name__ == "__main__":
    main()
