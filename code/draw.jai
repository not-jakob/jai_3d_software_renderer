draw :: () {
    // Change the mesh scale and rotation values per frame.
    mesh := *meshes[current_mesh_index];
    mesh_texture := mesh_textures[current_mesh_index];
    
    mesh.translation.z = 5;

    // Initialize the target looking at the positive z-axis.
    target: Vector3 = .{0, 0, 1};
    camera_yaw_rotation := mat4_make_rotation_y(camera.yaw);
    camera_pitch_rotation := mat4_make_rotation_x(camera.pitch);

    // Create camera rotation matrix based on yaw and pitch.
    camera_rotation := mat4_identity();
    camera_rotation = mat4_mul_mat4(camera_pitch_rotation, camera_rotation);
    camera_rotation = mat4_mul_mat4(camera_yaw_rotation, camera_rotation);

    camera_direction := mat4_mul_vec4(camera_rotation, vec4_from_vec3(target));
    camera.direction = vec3_from_vec4(camera_direction);

    // Offset the camera position in the direction where the camera is pointing at.
    target = vec3_add(camera.position, camera.direction);

    // Create view matrix.
    up_direction: Vector3 = .{0, 1, 0};
    view_matrix := mat4_look_at(camera.position, target, up_direction);

    // Matrices for scale, rotation, translation.
    scale_matrix := mat4_make_scale(mesh.scale.x, mesh.scale.y, mesh.scale.z);
    translation_matrix := mat4_make_translation(mesh.translation.x, mesh.translation.y, mesh.translation.z);

    rotation_matrix_x := mat4_make_rotation_x(mesh.rotation.x);
    rotation_matrix_y := mat4_make_rotation_y(mesh.rotation.y);
    rotation_matrix_z := mat4_make_rotation_z(mesh.rotation.z);

    for mesh.faces {
        face_vertices: [3] Vector3;

        face_vertices[0] = mesh.vertices[it.a];
        face_vertices[1] = mesh.vertices[it.b];
        face_vertices[2] = mesh.vertices[it.c];

        transformed_vertices: [3] Vector4;
        for face_vertices {
            transformed_vertex := vec4_from_vec3(it);
            world_matrix := mat4_identity();

            // Scale.
            world_matrix = mat4_mul_mat4(scale_matrix, world_matrix);

            // Rotate.
            world_matrix = mat4_mul_mat4(rotation_matrix_x, world_matrix);
            world_matrix = mat4_mul_mat4(rotation_matrix_y, world_matrix);
            world_matrix = mat4_mul_mat4(rotation_matrix_z, world_matrix);

            // Translate.
            world_matrix = mat4_mul_mat4(translation_matrix, world_matrix);

            // Multiply by world matrix.
            transformed_vertex = mat4_mul_vec4(world_matrix, transformed_vertex);

            // Multiply by view matrix by the vector to translate the scene to camera space.
            transformed_vertex = mat4_mul_vec4(view_matrix, transformed_vertex);

            transformed_vertices[it_index] = transformed_vertex;
        }

        // Backface culling.
        vector_a := vec3_from_vec4(transformed_vertices[0]); //   A
        vector_b := vec3_from_vec4(transformed_vertices[1]); //  / \
        vector_c := vec3_from_vec4(transformed_vertices[2]); // B - C

        // Get Vector substraction of B-A and C-A.
        vector_ab := vec3_sub(vector_b, vector_a);
        vector_ac := vec3_sub(vector_c, vector_a);
        vec3_normalize(*vector_ab);
        vec3_normalize(*vector_ac);

        // Find a vector between a point in the triangle and the camera origin.
        origin: Vector3 = .{0, 0, 0};
        camera_ray := vec3_sub(origin, vector_a);

        // Compute the face normal (using cross product to find perpendicular).
        normal := vec3_cross(vector_ab, vector_ac);
        vec3_normalize(*normal);

        // Calculate how aligned the camera ray is with the face normal (using dot product).
        dot_normal_camera := vec3_dot(normal, camera_ray);

        // Skip this triangle if face looks away from camera.
        if enable_backface_culling && dot_normal_camera < 0 then continue;

        //
        // Clipping
        //

        array_reset_keeping_memory(*polygon.vertices);
        array_reset_keeping_memory(*polygon.texcoordinates);
        array_reset_keeping_memory(*triangles_after_clipping);

        // Add vertices to polygon.
        array_add(*polygon.vertices, vec3_from_vec4(transformed_vertices[0]));
        array_add(*polygon.vertices, vec3_from_vec4(transformed_vertices[1]));
        array_add(*polygon.vertices, vec3_from_vec4(transformed_vertices[2]));

        // Add textcoordinates to polygon.
        array_add(*polygon.texcoordinates, it.a_uv);
        array_add(*polygon.texcoordinates, it.b_uv);
        array_add(*polygon.texcoordinates, it.c_uv);

        clip_polygon(*polygon);

        // Break the clipped polygon appart back into individual triangles.
        triangles_from_polygon(*polygon, *triangles_after_clipping);

        //
        // Projection
        //

        // Loop all triangle and there points to perform projection.
        for triangle_after_clipping: triangles_after_clipping {
            projected_triangle: Triangle;

            for triangle_after_clipping.points {
                projected_point := mat4_mul_vec4_project(proj_matrix, it);

                // Scale
                projected_point.x *= (window_width / 2.0);
                projected_point.y *= (window_height / 2.0);

                // Invert y values to account for flipped screen y coordinate
                projected_point.y *= -1;

                // Translate
                projected_point.x += (window_width / 2.0);
                projected_point.y += (window_height / 2.0);

                projected_triangle.points[it_index] = projected_point;
            }

            texcoords := triangle_after_clipping.textcoords;
            projected_triangle.textcoords = .[
                .{ texcoords[0].u, texcoords[0].v },
                .{ texcoords[1].u, texcoords[1].v },
                .{ texcoords[2].u, texcoords[2].v },
            ];

            // Flat light shading.
            light_intensity_factor := -vec3_dot(normal, light.direction);
            projected_triangle.color = light_apply_intensity(it.color, light_intensity_factor);

            // Save the projected triangle in the array of triangles to render.
            array_add(*triangles_to_render, projected_triangle);
        }
    }

    //
    // Drawing
    //

    line_color: u32 =  WHITE_COLOR;
    traingle_dots_color := BLUE_COLOR;

    // Loop all projected triangles and render them.
    for triangles_to_render {
        p := it.points;

        p0x := cast(s64) p[0].x;
        p0y := cast(s64) p[0].y;
        p1x := cast(s64) p[1].x;
        p1y := cast(s64) p[1].y;
        p2x := cast(s64) p[2].x;
        p2y := cast(s64) p[2].y;

        if draw_triangle_dots {
            size := window_width/300;
            half_size := size/2;
            draw_rect(p0x - half_size, p0y - half_size, size, size, traingle_dots_color);
            draw_rect(p1x - half_size, p1y - half_size, size, size, traingle_dots_color);
            draw_rect(p2x - half_size, p2y - half_size, size, size, traingle_dots_color);
        }

        if draw_texture && mesh_texture.texture.data != null {
            draw_textured_triangle(
                p0x, p0y, p[0].w, p[0].z, it.textcoords[0].u, it.textcoords[0].v,
                p1x, p1y, p[1].w, p[1].z, it.textcoords[1].u, it.textcoords[1].v,
                p2x, p2y, p[2].w, p[2].z, it.textcoords[2].u, it.textcoords[2].v,
                mesh_texture,
            );
        }

        if draw_filled_triangles || mesh_texture.texture.data == null{
            draw_filled_triangle(p0x, p0y, p[0].w, p[0].z, p1x, p1y, p[1].w, p[1].z, p2x, p2y, p[2].w, p[0].z, it.color);
        }

        if draw_wireframe {
            draw_line(p0x, p0y, p1x, p1y, line_color);
            draw_line(p1x, p1y, p2x, p2y, line_color);
            draw_line(p2x, p2y, p0x, p0y, line_color);
        }
    }

    array_reset_keeping_memory(*triangles_to_render);
}

draw_filled_triangle :: (x0: s64, y0: s64, w0: float32,
                         z0: float32, x1: s64, y1: s64, w1: float32,
                         z1: float32, x2: s64, y2: s64, w2: float32,
                         z2: float32, color: u32) {

    // Order vertices for y.
    ORDER_COORDINATES();

    drawing_code :: "draw_triangle_pixel(x, y, `color, point_a, point_b, point_c);";

    DRAW_TRIANGLE_PART(.top, drawing_code);
    DRAW_TRIANGLE_PART(.bottom, drawing_code);
}

draw_textured_triangle :: (x0: s64, y0: s64, w0: float32, z0: float32, u0: float32, v0: float32,
                           x1: s64, y1: s64, w1: float32, z1: float32, u1: float32, v1: float32,
                           x2: s64, y2: s64, w2: float32, z2: float32, u2: float32, v2: float32,
                           texture: Mesh_Texture) {
    // Order vertices for y with macro.
    ORDER_COORDINATES(order_uv_coordinates = true);

    // Flip t V component to account for inverted UV-coordinates (V grows downwards).
    v0 = 1-v0;
    v1 = 1-v1;
    v2 = 1-v2;

    drawing_code :: #string DONE
        draw_texel(x, y, `texture,
            point_a, point_b, point_c,
            .{ `u0, `v0 },
            .{ `u1, `v1 },
            .{ `u2, `v2 });
    DONE

    DRAW_TRIANGLE_PART(.top, drawing_code);
    DRAW_TRIANGLE_PART(.bottom, drawing_code);
}

// This macro can draw triangles for both color filled triangles and textured triangles.
DRAW_TRIANGLE_PART :: (part: Triangle_Part, drawing_code: string) #expand {
    point_a: Vector4 = .{xx `x0, xx `y0, `z0, `w0};
    point_b: Vector4 = .{xx `x1, xx `y1, `z1, `w1};
    point_c: Vector4 = .{xx `x2, xx `y2, `z2, `w2};

    #if part == .top {
        delta_y1 := `y1-`y0;
        delta_y2 := `y2-`y0;

        delta_x1 := `x1-`x0;
        delta_x2 := `x2-`x0;

        y_start := `y0;
        y_end :=  `y1;
    }

    #if part == .bottom {
        delta_y1 := `y2-`y1;
        delta_y2 := `y2-`y0;

        delta_x1 := `x2-`x1;
        delta_x2 := `x2-`x0;

        y_start := `y1;
        y_end :=  `y2;
    }

    
    if delta_y1 == S64_MIN || delta_y2 == S64_MIN {
        return;
    }
    
    inv_slope_1, inv_slope_2: float32;
    
    if delta_y1 != 0 {
        inv_slope_1 = cast(float32, delta_x1) / abs(delta_y1);
    }
    
    if delta_y2 != 0 {
        inv_slope_2 = cast(float32, delta_x2) / abs(delta_y2);
    }

    if delta_y1 != 0 {
        for y:y_start..y_end {
            x_start := cast(s64) (`x1 + (y - `y1) * inv_slope_1);
            x_end   := cast(s64) (`x0 + (y - `y0) * inv_slope_2);

            if x_end < x_start {
                swap(*x_start, *x_end);
            }

            for x:x_start..x_end {
                #insert drawing_code;
            }
        }
    }
}

draw_rect :: (x: s64, y: s64 , w: s64, h: s64, color: u32) {
    for iy: y..(y+h) {
        for ix: x..(x+w) {
            draw_pixel(ix, iy, color);
        }
    }
}

draw_line :: (x0: s64, y0: s64, x1: s64, y1: s64, color: u32) {
    delta_x := x1 - x0;
    delta_y := y1 - y0;
    
    if delta_x == S64_MIN || delta_y == S64_MIN {
        return;
    }

    side_length := ifx abs(delta_x) >= abs(delta_y) then abs(delta_x) else abs(delta_y);

    x_inc : float32 = delta_x / cast(float32, side_length);
    y_inc : float32 = delta_y / cast(float32, side_length);

    current_x := cast(float32, x0);
    current_y := cast(float32, y0);

    for i:0..side_length {
        inline draw_pixel(round(current_x), round(current_y), color);
        current_x += x_inc;
        current_y += y_inc;
    }
}

draw_triangle_pixel :: inline (x: s64, y: s64, color: u32,
                        point_a: Vector4, point_b: Vector4, point_c: Vector4) {
    point_p := Vector2.{xx x, xx y};
    a := Vector2.{point_a.x, point_a.y};
    b := Vector2.{point_b.x, point_b.y};
    c := Vector2.{point_c.x, point_c.y};

    weights := barycentric_weights(a, b, c, point_p);

    alpha := weights.x;
    beta  := weights.y;
    gamma := weights.z;

    interpolated_reciprocal_w := 1/point_a.w*alpha + 1/point_b.w*beta + 1/point_c.w*gamma;;

    // Flip reciprocal w for the z buffer.
    interpolated_reciprocal_w = 1.0 - interpolated_reciprocal_w;
    z_index := window_width*y + x;

    if z_index < 0 || z_index > z_buffer.count-1 then return;

    if interpolated_reciprocal_w < z_buffer[z_index] {
        draw_pixel(x, y, color);

        z_buffer[z_index] = interpolated_reciprocal_w;
    }
}

draw_pixel :: inline (x: s64, y: s64, color: u32) {
    if x >= window_width || y >= window_height || x < 0 || y < 0 then return;
    index := window_width*y + x;
    color_buffer[index] = color;
}

// Draw textured pixel at position x and y using interpolation.
draw_texel :: inline (x: s64, y: s64, mesh_texture: Mesh_Texture,
               point_a: Vector4, point_b: Vector4, point_c: Vector4,
               a_uv: Tex2, b_uv: Tex2, c_uv: Tex2) {

    point_p := Vector2.{xx x, xx y};
    a := Vector2.{point_a.x, point_a.y};
    b := Vector2.{point_b.x, point_b.y};
    c := Vector2.{point_c.x, point_c.y};

    weights := barycentric_weights(a, b, c, point_p);

    alpha := weights.x;
    beta  := weights.y;
    gamma := weights.z;

    // Perform the interpolation of all Vs and Us using barycentric weights.
    interpolated_u := a_uv.u/point_a.w*alpha + b_uv.u/point_b.w*beta + c_uv.u/point_c.w*gamma;
    interpolated_v := a_uv.v/point_a.w*alpha + b_uv.v/point_b.w*beta + c_uv.v/point_c.w*gamma;

    interpolated_reciprocal_w := 1/point_a.w*alpha + 1/point_b.w*beta + 1/point_c.w*gamma;;

    interpolated_u /= interpolated_reciprocal_w;
    interpolated_v /= interpolated_reciprocal_w;

    // Map the UV coordinates to the full texture width and height.
    interpolated_mesh_texture_width := cast(s64, interpolated_u * mesh_texture.texture_width);
    interpolated_mesh_texture_height := cast(s64, interpolated_v * mesh_texture.texture_height);
    
    if interpolated_mesh_texture_width == S64_MIN || interpolated_mesh_texture_height == S64_MIN {
        return;
    }
    
    tex_x := abs(interpolated_mesh_texture_width) % mesh_texture.texture_width;
    tex_y := abs(interpolated_mesh_texture_height) % mesh_texture.texture_height;

    // Flip interpolated w for the z buffer.
    interpolated_reciprocal_w = 1.0 - interpolated_reciprocal_w;

    z_index := window_width * y + x;
    texel_index := (mesh_texture.texture_width * tex_y) + tex_x;

    if texel_index < 0 || texel_index > mesh_texture.texture.count-1 then return;
    if z_index < 0 || z_index > z_buffer.count-1 then return;

    if interpolated_reciprocal_w < z_buffer[z_index] {

        texel := mesh_texture.texture[texel_index];
        draw_pixel(x, y, texel);

        z_buffer[z_index] = interpolated_reciprocal_w;
    }
}

light_apply_intensity :: (original_color: u32, percentage_factor: float32) -> u32 {
    clamped_percentage_factor := percentage_factor;
    Clamp(*clamped_percentage_factor, 0, 1);

    a := cast(u32)  (original_color & 0xFF000000);
    r := cast(u32) ((original_color & 0x00FF0000) * clamped_percentage_factor);
    g := cast(u32) ((original_color & 0x0000FF00) * clamped_percentage_factor);
    b := cast(u32) ((original_color & 0x000000FF) * clamped_percentage_factor);

    new_color := cast(u32) (a | (r & 0x00FF0000) | (g & 0x0000FF00) | (b & 0x000000FF));

    return new_color;
}

ORDER_COORDINATES :: (order_uv_coordinates := false) #expand {
    // Order vertices for y.
    if (`y0 > `y1) {
        swap(*`y0, *`y1);
        swap(*`x0, *`x1);
        swap(*`z0, *`z1);
        swap(*`w0, *`w1);

        #if order_uv_coordinates {
            swap(*`u0, *`u1);
            swap(*`v0, *`v1);
        }
    }

    if (`y1 > `y2) {
        swap(*`y1, *`y2);
        swap(*`x1, *`x2);
        swap(*`z1, *`z2);
        swap(*`w1, *`w2);

        #if order_uv_coordinates {
            swap(*`u1, *`u2);
            swap(*`v1, *`v2);
        }
    }

    if (`y0 > `y1) {
        swap(*`y0, *`y1);
        swap(*`x0, *`x1);
        swap(*`z0, *`z1);
        swap(*`w0, *`w1);

        #if order_uv_coordinates {
            swap(*`u0, *`u1);
            swap(*`v0, *`v1);
        }
    }
}

// Buffers
color_buffer: [] u32;
z_buffer: [] float32;

// Drawing flags
draw_wireframe := false;
draw_filled_triangles := false;
draw_triangle_dots := false;
draw_texture := true;
enable_backface_culling := true;

triangles_to_render: [..] Triangle;
light: Light;

current_mesh_index: s32;
meshes: [..] Mesh;
mesh_textures: [..] Mesh_Texture;

BLUE_COLOR: u32 : 0xFFFF0000;
WHITE_COLOR: u32 : 0xFFFFFFFF;
GRAY_COLOR: u32 : 0xFF808080;

Camera :: struct {
    position: Vector3;
    direction: Vector3;
    forward_velocity: Vector3;
    yaw: float32;
    pitch: float32;
}

camera: Camera = .{
    .{0, 0, 0},
    .{0, 0, 1},
    .{0, 0, 0},
    0.0,
    0.0
};

Light :: struct {
    direction: Vector3 = .{0, 0, 1};
}

Triangle_Part :: enum {
    top;
    bottom;
}

Mesh_Texture :: struct {
    texture: [] u32;
    texture_width: s32;
    texture_height: s32;
}