class_name NightwireCommandRouter
extends RefCounted
## Thin command boundary. All authoritative validation lives in the runtime/services.

func route(command: Dictionary, runtime: Node) -> Dictionary:
	if not is_instance_valid(runtime) or not runtime.has_method("_route_command_internal"):
		return {"status": "rejected", "code": "runtime_unavailable", "message": "Episode runtime is unavailable."}
	return runtime.call("_route_command_internal", command)
