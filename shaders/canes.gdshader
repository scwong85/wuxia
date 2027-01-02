// Bamboo: seen from both sides, without an outline, and it sways a little.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;
#define SEE_THROUGH
#define CANES
#include "ink.gdshaderinc"
#include "see_through.gdshaderinc"
#include "ink_body.gdshaderinc"
