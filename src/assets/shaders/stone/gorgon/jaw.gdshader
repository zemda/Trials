shader_type canvas_item;

#define OPENS
uniform vec2 wide = vec2(245.0, 184.0);
uniform vec2 corner = vec2(149.0, 61.0);
uniform vec2 joint = vec2(252.0, 53.0);
instance uniform float opens = 0.0;

#include "res://assets/shaders/stone/gorgon/head.gdshaderinc"
