shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, shadows_disabled;
// Asılı perdeler: kumaş gibi dalgalanır ama gölge almaz. Kıvrımların koyuluğu modele işlenmiştir;
// kendi üstlerine düşen gölge yalnızca dişli lekeler bırakır.

#include "cloth.gdshaderinc"
