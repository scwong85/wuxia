// Characters and scenery, each pigment broken into three brush tones.
// Vertex colour: the pigment, stored as sRGB. UV: how much 内功 colour the cloth takes, outline width.
shader_type spatial;
render_mode unshaded, cull_back;
#include "ink.gdshaderinc"

#include "ink_body.gdshaderinc"
