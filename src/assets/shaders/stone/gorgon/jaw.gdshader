shader_type canvas_item;

// Her jaw, a grid that hangs down from its joint and takes the cheek with it.
#define OPENS
// px of its picture, in it the corner of her mouth and the joint
uniform vec2 wide = vec2(245.0, 184.0);
uniform vec2 corner = vec2(149.0, 61.0);
uniform vec2 joint = vec2(252.0, 53.0);
// 1 wide open
instance uniform float opens = 0.0;

#include "res://assets/shaders/stone/gorgon/head.gdshaderinc"
