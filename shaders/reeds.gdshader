// Reeds higher than a person. The wind goes over them in long strokes, and they lean away and shake where somebody walks.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;
#define SEE_THROUGH
#define REEDS
#include "ink.gdshaderinc"
#include "see_through.gdshaderinc"
#include "ink_body.gdshaderinc"
