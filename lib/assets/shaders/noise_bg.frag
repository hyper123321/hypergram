// shaders/noise_bg.frag
#version 460 core

precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 u_resolution;
uniform float u_time;

out vec4 fragColor;

// Hàm tạo số ngẫu nhiên dựa trên tọa độ
float random (in vec2 st) {
    return fract(sin(dot(st.xy, vec2(12.9898,78.233))) * 43758.5453123);
}

// Hàm tạo nhiễu (Noise) mượt mà
float noise (in vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);

    // Four corners in 2D of a tile
    float a = random(i);
    float b = random(i + vec2(1.0, 0.0));
    float c = random(i + vec2(0.0, 1.0));
    float d = random(i + vec2(1.0, 1.0));

    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(a, b, u.x) +
    (c - a)* u.y * (1.0 - u.x) +
    (d - b) * u.x * u.y;
}

void main() {
    vec2 st = FlutterFragCoord().xy / u_resolution.xy;

    // Tỷ lệ khung hình để hạt không bị méo
    st.x *= u_resolution.x / u_resolution.y;

    // Màu sắc nhạt chủ đạo (Tím nhạt và Xanh nhạt)
    vec3 color1 = vec3(0.9, 0.85, 0.95); // Very light purple
    vec3 color2 = vec3(0.85, 0.9, 0.95); // Very light blue
    vec3 bgColor = vec3(0.98, 0.98, 0.98); // Almost white background

    // Tạo 2 lớp nhiễu di chuyển với tốc độ và hướng khác nhau
    // u_time giúp tạo chuyển động vô hạn
    vec2 movement1 = vec2(u_time * 0.05, u_time * 0.02);
    vec2 movement2 = vec2(-u_time * 0.03, u_time * 0.06);

    float n1 = noise(st * 3.0 + movement1); // Lớp nhiễu to
    float n2 = noise(st * 6.0 + movement2); // Lớp nhiễu nhỏ hơn

    // Kết hợp các lớp nhiễu
    float finalNoise = mix(n1, n2, 0.5);

    // Pha trộn màu sắc dựa trên độ nhiễu
    vec3 finalColor = mix(bgColor, color1, finalNoise);
    finalColor = mix(finalColor, color2, n2 * 0.5);

    // Thêm một chút nhiễu hạt nhỏ (grain) để tăng cảm giác "ngẫu nhiên điểm ảnh"
    float grain = random(st + u_time * 0.1) * 0.05;
    finalColor += grain;

    fragColor = vec4(finalColor, 1.0);
}