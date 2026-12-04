class_name RuntimeProfiler
extends RefCounted

## RuntimeProfiler.gd
## Lightweight performance & memory telemetry helper for Phase 8 profiling and regression benchmarks.

const DEFAULT_MAX_STATIC_MEMORY_MB: float = 256.0
const DEFAULT_MAX_DRAW_CALLS: int = 200


static func capture_snapshot() -> Dictionary:
	var static_mem_bytes: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	return {
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"object_count": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"node_count": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphan_node_count": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"static_memory_bytes": static_mem_bytes,
		"static_memory_mb": static_mem_bytes / (1024.0 * 1024.0),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	}


static func evaluate_budget(
	snapshot: Dictionary,
	max_static_mb: float = DEFAULT_MAX_STATIC_MEMORY_MB,
	max_draw_calls: int = DEFAULT_MAX_DRAW_CALLS
) -> Dictionary:
	var mem_mb: float = float(snapshot.get("static_memory_mb", 0.0))
	var draw_calls: int = int(snapshot.get("draw_calls", 0))
	var memory_ok: bool = mem_mb <= max_static_mb
	var draw_calls_ok: bool = draw_calls <= max_draw_calls
	return {
		"within_budget": memory_ok and draw_calls_ok,
		"memory_ok": memory_ok,
		"draw_calls_ok": draw_calls_ok,
		"static_memory_mb": mem_mb,
		"draw_calls": draw_calls
	}
