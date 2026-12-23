@abstract
class_name CameraFollower
extends RefCounted


@abstract func cut() -> void
@abstract func step(lead: Vector2, shake: Vector2, delta: float) -> void
@abstract func turn() -> bool
@abstract func picture() -> Transform2D
@abstract func flip() -> Transform2D
