// VS-01k: Ashmark ground (GroundKit). Flat ground patches only: the texture is projected from above
// in world space, so patches of any size and rotation tile seamlessly with their neighbours.
// The code lives in ground.gdshaderinc; ground_edge.gdshader is the soft-edged variant (VS-01c).
shader_type spatial;

#include "res://shaders/ground.gdshaderinc"
