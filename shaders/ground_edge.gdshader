// VS-01c: Ashmark ground patch with a soft, noisy border (GroundKit.patch_material, LayoutGround.edge).
// Same look as ground.gdshader; the border is cut by alpha scissor (opaque pipeline).
shader_type spatial;

#define SOFT_EDGE
#include "res://shaders/ground.gdshaderinc"
