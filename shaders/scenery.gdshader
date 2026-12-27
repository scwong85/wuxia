// Houses, trees and rocks: painted like people, but they thin out where they hide the hero.
shader_type spatial;
render_mode unshaded, cull_back;
#define SEE_THROUGH
#include "ink.gdshaderinc"
#include "see_through.gdshaderinc"
#include "ink_body.gdshaderinc"
