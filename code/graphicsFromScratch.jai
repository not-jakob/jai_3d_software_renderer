main :: () {
    #if OS == .WINDOWS {
        Windows.SetProcessDPIAware();
        // Windows is very bad at thread-switching by default unless you do this. Sad.
        Windows.timeBeginPeriod(1);
    }

    //
    // Window setup.
    //

    window_height  = 1080;
    window_width = 1920;

    window = create_window(window_width, window_height, "GraphicsFromScratch");

    // Actual render size in pixels can be different from the window dimensions we specified above (for example on high-resolution displays on macOS/iOS).
    window_width, window_height = get_render_dimensions(window);

    set_render_target(window, .LEFT_HANDED);
    
    #if OS == .WINDOWS then vsync_is_on = cast(bool) GL.wglSwapIntervalEXT(1);

    set_up_draw_buffers();
    
    //
    // Model loading.
    //
    
    // Read all files in blog posts folder.    
    file_names : [..] string;
    visitor :: (info: *File_Visit_Info, user_data: *[..] string) {
        file_name := tprint(info.short_name);
        array_add(user_data, file_name);
    }
    
    make_directory_if_it_does_not_exist("models");
    visit_files("models", false, *file_names , visitor, follow_directory_symlinks=false);

    obj_files: [..] string;

    for file_names {
        if ends_with(it, ".obj") {
            array_add(*obj_files, it);
        }
    }
    
    for obj_files {
        load_obj_file(tprint("models/%", it));
        
        ok, png_file := split_from_left(it, ".");
        assert(ok);
        
        png_file = tprint("models/%.png", png_file);
        load_texture_into_array(png_file);        
    }

    //
    // Init GetRect.
    //

    // We only need GetRect for the model dropdown selection.    
    using GetRect;
    init_fonts();
    ui_init();
    proc := default_theme_procs[0];
    main_theme := proc();
    set_default_theme(main_theme);

    //
    // Main loop.
    //

    frame_time_start: Apollo_Time;
    while !quit {
        previous_frame_time_start := frame_time_start;
        frame_time_start = current_time_monotonic();

        delta_time = cast(float32, to_milliseconds(frame_time_start-previous_frame_time_start))/1000;

        Input.update_window_events();

        for Input.get_window_resizes() {
            update_window(it.window);  // Simp will do nothing if it doesn't care about this window.

            if it.window == window {
                should_reinit := (it.width != window_width) || (it.height != window_height);

                if should_reinit {
                    window_width = it.width;
                    window_height = it.height;

                    set_up_draw_buffers();

                    init_fonts();  // Resize the font for the new window size.
                }
            }
        }

        mesh := *meshes[current_mesh_index];
        for Input.events_this_frame {
            GetRect.getrect_handle_event(it);

            if it.type == .QUIT then quit = true;

            if it.type == .KEYBOARD && it.key_pressed {
                if it.key_code ==  {

                    case .ESCAPE; quit = true;

                    case .ARROW_UP;
                        mesh.rotation.x += 2 * delta_time;

                    case .ARROW_DOWN;
                        mesh.rotation.x -= 2 * delta_time;

                    case .ARROW_LEFT;
                        mesh.rotation.y += 2 * delta_time;

                    case .ARROW_RIGHT;
                        mesh.rotation.y -= 2 * delta_time;

                    case #char "W";
                        camera.forward_velocity = vec3_multi(camera.direction, 5 * delta_time);
                        camera.position = vec3_add(camera.position, camera.forward_velocity);

                    case #char "S";
                        camera.forward_velocity = vec3_multi(camera.direction, 5 * delta_time);
                        camera.position = vec3_sub(camera.position, camera.forward_velocity);

                    case #char "1"; {
                        draw_wireframe        = true;
                        draw_triangle_dots    = true;
                        draw_filled_triangles = false;
                        draw_texture          = false;
                    }

                    case #char "2";  {
                        draw_wireframe        = true;
                        draw_triangle_dots    = false;
                        draw_filled_triangles = false;
                        draw_texture          = false;
                    }

                    case #char "3";  {
                        draw_wireframe        = false;
                        draw_triangle_dots    = false;
                        draw_filled_triangles = true;
                        draw_texture          = false;
                    }

                    case #char "4";  {
                        draw_wireframe        = true;
                        draw_triangle_dots    = false;
                        draw_filled_triangles = true;
                        draw_texture          = false;
                    }

                    case #char "5";  {
                        draw_wireframe        = true;
                        draw_triangle_dots    = false;
                        draw_filled_triangles = false;
                        draw_texture          = true;
                    }

                    case #char "6"; {
                        draw_wireframe        = false;
                        draw_triangle_dots    = false;
                        draw_filled_triangles = false;
                        draw_texture          = true;
                    }

                    case #char "C";  {
                        enable_backface_culling = true;
                    }

                    case #char "V";  {
                        enable_backface_culling = false;
                    }

                }
            }
        }

        //
        // Drawing.
        //

        // Thsi function is where the actual software rendering takes place.
        draw();
            
        clear_render_target(.2, .2, .2, 1);

        ok := texture_load_from_bitmap(*window_texture, *window_bitmap);
        assert(ok, "Could not load texture from bitmap.");

        // Draw final big texture.
        set_shader_for_images(*window_texture);
        immediate_quad(0, 0, xx window_width, xx window_height, .{1,1,1,1});

        //
        // Other descriptive ui stuff.
        //

        k := cast(float32, window_height/20);

        text_x := cast(s64, k/3);
        text_y := cast(s64, window_height - k/3);

        // Vsync indicator.
        vsync_text_width: s64;
        vsync_text: string;

        if vsync_is_on {
            vsync_text = "Vsync: On";
            vsync_text_width = prepare_text(main_font, vsync_text);
        }

        else {
            vsync_text = "Vsync: Off";
            vsync_text_width = prepare_text(main_font, vsync_text);
        }

        draw_text(main_font, window_width-vsync_text_width-text_x, text_y, vsync_text);

        // GetRect dropdown to select models.
        current_time := seconds_since_init();
        x, y, width, height := get_dimensions(window, false);
        ui_per_frame_update(window, width, height, current_time);
        
        dropdown_theme := main_theme.dropdown_theme;
                    
        r := get_rect(k/3, k/3 , k*6, k*0.8);
        pressed := dropdown(r, obj_files, *current_mesh_index, *dropdown_theme);

        // Frame time.
        frame_time_end := current_time_monotonic();
        time_passed_in_ms := to_milliseconds(frame_time_end-frame_time_start);

        frame_time_text := tprint("Ms per frame: %1", time_passed_in_ms);

        draw_text(main_font, text_x, text_y, frame_time_text);

        //
        // End of frame clean up.
        //

        // Clear color buffer.
        memset(color_buffer.data, 0, color_buffer.count*size_of(u32));

        // Clear z buffer.
        for * z_buffer { it.* = 1.0; }

        draw_popups();
        swap_buffers(window);

        //
        // Sleep
        //

        // Sleep if vsync is disabled.
        milliseconds_to_sleep := cast(s32, FRAME_TIME_TARGET_IN_MS - time_passed_in_ms);
        if(!vsync_is_on && milliseconds_to_sleep > 0) sleep_milliseconds(milliseconds_to_sleep);
    }
}

window_width: s32;
window_height: s32;

delta_time: float32;

#load "draw.jai";
#load "math.jai";

#import "File_Utilities";
#import "Window_Creation";
#import "Basic";
#import "Math";
#import "Simp";
#import "File";
#import "String";
#import "stb_image";

GetRect :: #import "GetRect_LeftHanded";
Input :: #import "Input";
GL :: #import "GL";

#if OS == .WINDOWS {
    Windows :: #import "Windows";
}

#scope_file
load_obj_file :: (file_name: string) {
    obj_string, ok := read_entire_file(file_name);
    assert(ok);

    file_lines := split(obj_string, "\n");

    mesh: Mesh;

    texcoords: [..] Tex2;

    for file_lines {
        if starts_with(it, "vt"){
            vt := split(it, " ");

            v := string_to_float(vt[1]);
            u := string_to_float(vt[2]);

            array_add(*texcoords, .{v, u});
        }
    }

    for file_lines {
        if starts_with(it, "v ") {

            v := split(it, " ");
            assert(v.count == 4);

            x := string_to_float(v[1]);
            y := string_to_float(v[2]);
            z := string_to_float(v[3]);

            array_add(*mesh.vertices, .{x, y, z});
        }

        else if starts_with(it, "f ") {
            f := split(it, " ");
            assert(f.count == 4);

            f_left: string;
            f_splits: [] string;

            f_splits = split(f[1],"/");
            a := string_to_int(f_splits[0]) - 1;
            a_vu_index := string_to_int(f_splits[1]);

            f_splits = split(f[2],"/");
            b := string_to_int(f_splits[0]) - 1;
            b_vu_index := string_to_int(f_splits[1]);

            f_splits = split(f[3],"/");
            c := string_to_int(f_splits[0]) - 1;
            c_vu_index := string_to_int(f_splits[1]);

            a_vu := texcoords[a_vu_index - 1];
            b_vu := texcoords[b_vu_index - 1];
            c_vu := texcoords[c_vu_index - 1];

            array_add(*mesh.faces, .{a, b, c, a_vu, b_vu, c_vu, GRAY_COLOR});
        }
    }

    array_reset(*texcoords);
    
    array_add(*meshes, mesh);
}

load_texture_into_array :: (file_name: string) {
    mesh_texture: Mesh_Texture;

    channels_in_file: s32;
    png_data := stbi_load(temp_c_string(file_name), *mesh_texture.texture_width, *mesh_texture.texture_height, *channels_in_file, 0);

    if png_data != null {
        assert(channels_in_file == 4, tprint("Png has %1 channels, but it must have 4 channels.", channels_in_file));
    
        mesh_texture.texture.data = cast(*u32) png_data;
        mesh_texture.texture.count = mesh_texture.texture_width*mesh_texture.texture_height;
    }
    
    array_add(*mesh_textures, mesh_texture);
}

init_fonts :: () {
    pixel_height := window_height / 50;

    main_font = get_font_at_size(font_memory, pixel_height);
    assert(main_font != null);
}

set_up_draw_buffers :: () {
    if color_buffer.data != null then free(color_buffer.data);
    if z_buffer.data != null then free(z_buffer.data);

    texture_format: Texture_Format = .RGBA8;

    window_texture = texture_create_render_target(window_width, window_height, texture_format);

    z_buffer = NewArray(window_width*window_height, float32);
    color_buffer = NewArray(window_width*window_height, u32);

    {
        using window_bitmap;

        width = window_width;
        height = window_height;
        mipmap_count = 1;

        bpp := get_image_bytes_per_texel(texture_format);

        // We just give this bitmap the pointer of color_buffer. In the drawing code we then always
        // use the color_buffer to draw stuff into.
        data.data = cast(*u8) color_buffer.data;
        data.count = color_buffer.count*size_of(u32);
        stride = xx (window_width*bpp);

        format = texture_format;
        flags  |= .FREE_DATA_ON_DEINIT;
    }

    aspect_ratio_x := cast(float32, window_width) / cast(float32, window_height);
    aspect_ratio_y := cast(float32, window_height) / cast(float32, window_width);

    fov_y: float32 = PI/3.0;
    fov_x: float32 = atan(tan(fov_y/2) * aspect_ratio_x) * 2.0;

    z_near := 0.1;
    z_far: float32 = 100.0;

    proj_matrix = mat4_make_perspective(fov_y, aspect_ratio_y, z_near, z_far);

    // Initialize frustum planes with a point and a normal.
    initialize_frustum_planes(fov_x, fov_y, z_near, z_far);
}

main_font: *Dynamic_Font;

color_buffer_bitmap: Bitmap;

FRAME_RATE_TARGET :: 60;
FRAME_TIME_TARGET_IN_MS :: 1000/FRAME_RATE_TARGET;

quit := false;
window: Window_Type;

window_texture: Texture;
window_bitmap: Bitmap;
vsync_is_on := false;

font_memory :: #run -> [] u8 {
    memory, ok := read_entire_file("OpenSans-BoldItalic.ttf");
    assert(ok, "Could not load font file at compile time.");

    return cast([] u8,  memory);
}

#run #if OS == .WINDOWS && !DEBUG_BUILD {
    WR :: #import "Windows_Resources";
    WR.disable_runtime_console();
}