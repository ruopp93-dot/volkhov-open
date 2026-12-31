extends RefCounted

# Shared once across V3, streets and terrain. No 1K source maps on the GPU.
static var textures: Array[ImageTexture] = []
static var scales := PackedFloat32Array()

static func bind_to(material: ShaderMaterial) -> void:
 if textures.is_empty():
  var file := FileAccess.open("res://pbr31.bin", FileAccess.READ)
  if file == null or file.get_buffer(4).get_string_from_ascii() != "PBR1":
   push_error("Missing or invalid PBR atlas")
   return
  scales = file.get_buffer(64).to_float32_array()
  for i in range(2):
   var image := Image.new()
   if image.load_webp_from_buffer(file.get_buffer(file.get_32())) != OK:
    textures.clear()
    push_error("Invalid PBR atlas image")
    return
   image.generate_mipmaps()
   textures.append(ImageTexture.create_from_image(image))
 material.set_shader_parameter("pbr_color", textures[0])
 material.set_shader_parameter("pbr_detail", textures[1])
 material.set_shader_parameter("pbr_scale", scales)
