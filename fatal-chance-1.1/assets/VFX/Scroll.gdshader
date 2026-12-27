shader_type canvas_item; 

uniform vec2 direction; //x or y direction
uniform float speed; //speed value

varying vec4 modulate; //grab colors after modulate/self-modulate

void vertex() //applies to every vertex
{
	modulate = COLOR;
}

void fragment() //applies to every pixel
{
	vec2 move = direction * TIME * speed; //creates offset
	COLOR = texture(TEXTURE, UV+move) * modulate; //set color
}
