shader_type canvas_item;

// Head and jaw of one of her snakes. Its fangs unfold as it gapes.
#define VIPER
// 1 wide open
instance uniform float gape = 0.0;
instance uniform float called = 0.0;

#include "res://assets/shaders/stone/gorgon/head.gdshaderinc"
