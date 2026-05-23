//
// Vector 3
//

vec3_rotate_x :: (v: Vector3, angle: float32) -> Vector3 {
    rotatet_vector := Vector3.{
        x = v.x,
        y = v.y * cos(angle) - v.z * sin(angle),
        z = v.y * sin(angle) + v.z * cos(angle)
    };
    return rotatet_vector;
}

vec3_rotate_y :: (v: Vector3, angle: float32) -> Vector3 {
    rotatet_vector := Vector3.{
        x = v.x * cos(angle) - v.z * sin(angle),
        y = v.y,
        z = v.x * sin(angle) + v.z * cos(angle)
    };
    return rotatet_vector;
}

vec3_rotate_z :: (v: Vector3, angle: float32) -> Vector3 {
    rotatet_vector := Vector3.{
        x = v.x * cos(angle) - v.y * sin(angle),
        y = v.x * sin(angle) + v.y * cos(angle),
        z = v.z
    };
    return rotatet_vector;
}

vec3_cross :: (a: Vector3, b : Vector3) -> Vector3 {
    result := Vector3.{
        x = a.y*b.z - a.z*b.y,
        y = a.z*b.x - a.x*b.z,
        z = a.x*b.y - a.y*b.x
    };
    return result;
}

vec3_normalize :: (vec: *Vector3) {
    length := sqrt(vec.x*vec.x + vec.y*vec.y + vec.z*vec.z);
    vec.x /= length;
    vec.y /= length;
    vec.z /= length;
}

vec3_dot :: (a: Vector3, b: Vector3) -> float32 {
    return (a.x * b.x) + (a.y * b.y) + (a.z * b.z);
}

vec3_add :: (v1: Vector3, v2: Vector3) -> Vector3 {
    return .{v1.x + v2.x, v1.y + v2.y, v1.z + v2.z};
}

vec3_sub :: (v1: Vector3, v2: Vector3) -> Vector3 {
    return .{v1.x - v2.x,
             v1.y - v2.y,
             v1.z - v2.z };
}

vec3_div :: (v: Vector3, factor: float32) -> Vector3 {
    return .{v.x/factor, v.y/factor, v.z/factor};
}
vec3_multi :: (v: Vector3, factor: float32) -> Vector3 {
    return .{v.x*factor, v.y*factor, v.z*factor};
}

vec3_lenght :: (v: Vector3) -> float32 {
    return sqrt(v.x*v.x + v.y*v.y + v.z*v.z);
}

//
// Vector 2
//

vec2_dot :: (a: Vector2, b: Vector2) -> float32 {
    return (a.x * b.x) + (a.y * b.y);
}

vec2_lenght :: (v: Vector2) -> float32 {
    return sqrt(v.x*v.x + v.y*v.y);
}

vec2_add :: (v1: Vector2, v2: Vector2) -> Vector2 {
    return .{v1.x + v2.x, v1.y + v2.y};
}

vec2_sub :: (v1: Vector2, v2: Vector2) -> Vector2 {
    return .{v1.x - v2.x, v1.y - v2.y};
}

vec2_multi :: (v: Vector2, factor: float32) -> Vector2 {
    return .{v.x * factor, v.y * factor};
}

vec2_div :: (v: Vector2, factor: float32) -> Vector2 {
    return .{v.x / factor, v.y / factor};
}

//
// Matrix
//

vec4_from_vec3 :: (v: Vector3) -> Vector4 {
    return .{v.x, v.y, v.z, 1};
}

vec3_from_vec4 :: (v: Vector4) -> Vector3 {
    return .{v.x, v.y, v.z};
}

mat4_look_at :: (eye: Vector3, target: Vector3, up: Vector3) -> Mat4 {
    z := vec3_sub(target, eye);
    vec3_normalize(*z);

    x := vec3_cross(up, z);
    vec3_normalize(*x);

    y := vec3_cross(z, x);

    view_matrix: Mat4 = .[
        .[ x.x, x.y, x.z, -vec3_dot(x, eye) ],
        .[ y.x, y.y, y.z, -vec3_dot(y, eye) ],
        .[ z.x, z.x, z.z, -vec3_dot(z, eye) ],
        .[   0,   0,   0,                 1 ],
    ];

    return view_matrix;
}

mat4_make_perspective :: (fov: float32, aspect: float32, znear: float32, zfar: float32) -> Mat4 {
    // | (h/w)*1/tan(fov/2)             0              0                 0 |
    // |                  0  1/tan(fov/2)              0                 0 |
    // |                  0             0     zf/(zf-zn)  (-zf*zn)/(zf-zn) |
    // |                  0             0              1                 0 |

    m: Mat4;
    m[0][0] = aspect * (1 / tan(fov/2));
    m[1][1] = 1 / tan(fov/2);
    m[2][2] = zfar / (zfar - znear);
    m[2][3] = (-zfar * znear) / (zfar - znear);
    m[3][2] = 1.0;

    return m;
}

mat4_mul_vec4_project :: (mat_proj: Mat4, v: Vector4) -> Vector4 {
    // multiply the projection matrix by our original vector
    result := mat4_mul_vec4(mat_proj, v);

    // perform perspective divide with original z-value that is now stored in w
    w := result.w;
    if (w != 0) {
        result.x /= w;
        result.y /= w;
        result.z /= w;
    }

    return result;
}

mat4_identity :: () -> Mat4 {
    m: Mat4 = .[
        .[1, 0, 0, 0],
        .[0, 1, 0, 0],
        .[0, 0, 1, 0],
        .[0, 0, 0, 1],
    ];

    return m;
}

mat4_mul_mat4 :: (a: Mat4, b: Mat4) -> Mat4 {
    m: Mat4;

    for i:0..3 {
        for j:0..3 {
            m[i][j] = a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j] + a[i][3] * b[3][j];
        }
    }

    return m;
}

mat4_make_scale :: (sx: float32, sy: float32, sz: float32) -> Mat4 {
    // | x 0 0 0 |
    // | 0 y 0 0 |
    // | 0 0 z 0 |
    // | 0 0 0 1 |
    m := mat4_identity();

    m[0][0] = sx;
    m[1][1] = sy;
    m[2][2] = sz;

    return m;
}

mat4_make_translation :: (tx: float32, ty: float32, tz: float32) -> Mat4 {
    // | 1 0 0 x |
    // | 0 1 0 y |
    // | 0 0 1 z |
    // | 0 0 0 1 |
    m := mat4_identity();

    m[0][3] = tx;
    m[1][3] = ty;
    m[2][3] = tz;

    return m;
}

mat4_make_rotation_z :: (angle: float32) -> Mat4 {
    // | c -s  0  0 |
    // | s  c  0  0 |
    // | 0  0  1  0 |
    // | 0  0  0  1 |
    c := cos(angle);
    s := sin(angle);

    m := mat4_identity();

    m[0][0] = c;
    m[0][1] = -s;
    m[1][0] = s;
    m[1][1] = c;

    return m;
}

mat4_make_rotation_x :: (angle: float32) -> Mat4 {
    // | 1  0  0  0 |
    // | 0  c -s  0 |
    // | 0  s  c  0 |
    // | 0  0  0  1 |
    c := cos(angle);
    s := sin(angle);

    m := mat4_identity();

    m[1][1] = c;
    m[1][2] = -s;
    m[2][1] = s;
    m[2][2] = c;

    return m;
}

mat4_make_rotation_y :: (angle: float32) -> Mat4 {
    // | c  0  s  0 |
    // | 0  1  0  0 |
    // |-s  0  c  0 |
    // | 0  0  0  1 |
    c := cos(angle);
    s := sin(angle);

    m := mat4_identity();

    m[0][0] = c;
    m[0][2] = s;
    m[2][0] = -s;
    m[2][2] = c;

    return m;
}

mat4_mul_vec4 :: (m: Mat4, v: Vector4) -> Vector4 {
    result: Vector4;

    result.x = m[0][0] * v.x + m[0][1] * v.y + m[0][2] * v.z + m[0][3] * v.w;
    result.y = m[1][0] * v.x + m[1][1] * v.y + m[1][2] * v.z + m[1][3] * v.w;
    result.z = m[2][0] * v.x + m[2][1] * v.y + m[2][2] * v.z + m[2][3] * v.w;
    result.w = m[3][0] * v.x + m[3][1] * v.y + m[3][2] * v.z + m[3][3] * v.w;

    return result;
}

//
// Other math stuff.
//

clip_polygon_against_plane :: (polygon: *Polygon, plane: PlaneType) {
    if polygon.vertices.count == 0 then return;

    inside_vertices: [..] Vector3;
    inside_vertices.allocator = temp;

    inside_texcoordinates: [..] Tex2;
    inside_texcoordinates.allocator = temp;

    plane_point := frustum_planes[plane].point;
    plane_normal := frustum_planes[plane].normal;

    current_vertex: Vector3;
    current_texcoordinate: Tex2;
    current_dot: float32;

    previous_vertex := polygon.vertices[polygon.vertices.count-1];
    previous_texcoordinate := polygon.texcoordinates[polygon.texcoordinates.count-1];
    previous_dot := vec3_dot(vec3_sub(previous_vertex, plane_point), plane_normal);

    for polygon.vertices {
        current_vertex = it;
        current_texcoordinate = polygon.texcoordinates[it_index];

        current_dot = vec3_dot(vec3_sub(current_vertex, plane_point), plane_normal);
        // Checks if we changed form inside to outside or from outside to inside.
        if (current_dot*previous_dot) < 0 {
            t: float32 = previous_dot/(previous_dot - current_dot);

            intersection_point: Vector3 = .{
                x = lerp(previous_vertex.x, current_vertex.x, t),
                y = lerp(previous_vertex.y, current_vertex.y, t),
                z = lerp(previous_vertex.z, current_vertex.z, t)
            };

            interpolated_texcoordinate: Tex2 = .{
                u = lerp(previous_texcoordinate.u, current_texcoordinate.u, t),
                v = lerp(previous_texcoordinate.v, current_texcoordinate.v, t),
            };

            array_add(*inside_vertices, intersection_point);
            array_add(*inside_texcoordinates, interpolated_texcoordinate);
        }

        // Current vertex is inside the plane.
        if current_dot > 0 {
            array_add(*inside_vertices, current_vertex);
            array_add(*inside_texcoordinates, current_texcoordinate);
        }

        previous_dot = current_dot;
        previous_vertex = current_vertex;
        previous_texcoordinate = current_texcoordinate;
    }

    // Replace polygon with new inside vertices and uv coordinates.
    array_reset_keeping_memory(*polygon.vertices);
    array_reset_keeping_memory(*polygon.texcoordinates);

    for inside_vertices {
        array_add(*polygon.vertices, it);
        array_add(*polygon.texcoordinates, inside_texcoordinates[it_index]);
    }
}

clip_polygon :: (polygon: *Polygon) {
    clip_polygon_against_plane(polygon, .LEFT_FRUSTUM_PLANE);
    clip_polygon_against_plane(polygon, .RIGHT_FRUSTUM_PLANE);
    clip_polygon_against_plane(polygon, .TOP_FRUSTUM_PLANE);
    clip_polygon_against_plane(polygon, .BOTTOM_FRUSTUM_PLANE);
    clip_polygon_against_plane(polygon, .NEAR_FRUSTUM_PLANE);
    clip_polygon_against_plane(polygon, .FAR_FRUSTUM_PLANE);
}

triangles_from_polygon :: (polygon: *Polygon, triangles: * [..] Triangle) {
    for i:0..(polygon.vertices.count - 3) {
        index0 := 0;
        index1 := i + 1;
        index2 := i + 2;

        triangle: Triangle;
        triangle.points[0] = vec4_from_vec3(polygon.vertices[index0]);
        triangle.points[1] = vec4_from_vec3(polygon.vertices[index1]);
        triangle.points[2] = vec4_from_vec3(polygon.vertices[index2]);

        triangle.textcoords[0] = polygon.texcoordinates[index0];
        triangle.textcoords[1] = polygon.texcoordinates[index1];
        triangle.textcoords[2] = polygon.texcoordinates[index2];

        array_add(triangles, triangle);
    }
}

initialize_frustum_planes :: (fov_x: float32, fov_y: float32, z_near: float32, z_far:float32) {
    using PlaneType;

	cos_half_fov_y := cos(fov_y/2);
	sin_half_fov_x := sin(fov_x/2);

	cos_half_fov_x := cos(fov_x/2);
	sin_half_fov_y := sin(fov_y/2);

	frustum_planes[LEFT_FRUSTUM_PLANE].point  = .{0, 0, 0};
	frustum_planes[LEFT_FRUSTUM_PLANE].normal = .{cos_half_fov_x, 0, sin_half_fov_x};

	frustum_planes[RIGHT_FRUSTUM_PLANE].point  = .{0, 0, 0};
	frustum_planes[RIGHT_FRUSTUM_PLANE].normal = .{-cos_half_fov_x, 0, sin_half_fov_x};

	frustum_planes[TOP_FRUSTUM_PLANE].point  = .{0, 0, 0};
	frustum_planes[TOP_FRUSTUM_PLANE].normal = .{ 0, -cos_half_fov_y, sin_half_fov_y};

	frustum_planes[BOTTOM_FRUSTUM_PLANE].point = .{0, 0, 0};
	frustum_planes[BOTTOM_FRUSTUM_PLANE].normal = .{0, cos_half_fov_y, sin_half_fov_y};

	frustum_planes[NEAR_FRUSTUM_PLANE].point = .{0, 0, z_near};
	frustum_planes[NEAR_FRUSTUM_PLANE].normal = .{0, 0, 1};

	frustum_planes[FAR_FRUSTUM_PLANE].point = .{0, 0, z_far};
	frustum_planes[FAR_FRUSTUM_PLANE].normal = .{0, 0, -1};
}

barycentric_weights :: (a: Vector2, b: Vector2, c: Vector2, p: Vector2) -> Vector3 {
    // Find vertices between ABC an p.
    ac := vec2_sub(c, a);
    ab := vec2_sub(b, a);
    ap := vec2_sub(p, a);
    pc := vec2_sub(c, p);
    pb := vec2_sub(b, p);

    // Area of the full parallelogram (Triangle ABC) using cross product.
    area_parallelogram_abc := ac.x * ab.y - ac.y * ab.x;

    // Area of parallelogram PBC.
    alpha := (pc.x * pb.y - pc.y * pb.x) / area_parallelogram_abc;

    // Area of parallelogram APC.
    beta  := (ac.x * ap.y - ac.y * ap.x) / area_parallelogram_abc;

    gamma: float32 = 1.0 - alpha - beta;

    return .{alpha, beta, gamma};
}

round :: (number: float32) -> s64 {
    sign := ifx number < 0 then -1 else 1;
    abs_number := abs(number);
    number_floor := floor(abs_number);

    reminder := abs_number - number_floor;

    rounded_number: s64;
    if reminder < 0.5 {
        rounded_number = cast(s64) (number_floor * sign);
    } else {
        rounded_number = cast(s64) ((number_floor + 1) * sign);
    }

    return rounded_number;
}

polygon: Polygon;
proj_matrix: Mat4;

NUM_PLANES :: #run enum_highest_value(PlaneType)+1;
frustum_planes: [NUM_PLANES] Plane;
triangles_after_clipping: [..] Triangle;

Face :: struct {
    a, b, c: s64;
    a_uv, b_uv, c_uv: Tex2;
    color: u32;
};

Tex2 :: struct {
    u: float32;
    v: float32;
}

PlaneType :: enum {
    LEFT_FRUSTUM_PLANE;
    RIGHT_FRUSTUM_PLANE;
    TOP_FRUSTUM_PLANE;
    BOTTOM_FRUSTUM_PLANE;
    NEAR_FRUSTUM_PLANE;
    FAR_FRUSTUM_PLANE;
};

Plane :: struct {
    point: Vector3;
    normal: Vector3;
}

Polygon :: struct {
    vertices: [..] Vector3;
    texcoordinates: [..] Tex2;
}

Triangle :: struct {
    points: [3] Vector4;
    textcoords: [3] Tex2;
    color: u32;
};

Mat4 :: [4][4] float;

Mesh :: struct {
    vertices: [..] Vector3;
    faces: [..]    Face;
    rotation:      Vector3 = .{0, 0 ,0};
    scale:         Vector3 = .{1, 1, 1};
    translation:   Vector3 = .{0, 0, 0};
}