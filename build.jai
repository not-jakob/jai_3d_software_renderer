build :: () {    
    options := get_build_options();
    args := options.compile_time_command_line;

    if args.count == 0 { 
        print("Error: No arguments were given. In order to compile you have to give one of these valid options: 'debug, release'");    
    } else {        
        build_debug      := false;
        build_release    := false;
        
        for arg:args {
            if arg == {
                case "debug";
                build_debug = true;
                case "release";
                build_release = true;
                case; {
                    print("Error: Command line argument #%, '%', is invalid. Valid options are: 'debug, release'", it_index+1, arg);
                    return;
                }
            }
        }

        if !build_debug && !build_release {
            print("Error: You have to give one of the following options for the build: debug, release.");
            return;
        }
                
        workspace := compiler_create_workspace();
        import_path: [..] string;
        array_add(*import_path, "../modules");
        array_add(*import_path, ..options.import_path);
        options.import_path = import_path;

        options.output_executable_name = "GraphicsFromScratch";
        options.intermediate_path      = "build/.temp_build_files";
        set_build_options_dc(.{do_output=false});

        if build_debug {            
            print("\nBuilding GraphicsFromScratch: Debug...\n"); 
            
            set_optimization(*options, .DEBUG);            
            options.backend = .X64;
            options.text_output_flags = 0;
            
            options.array_bounds_check = .ON;
            options.null_pointer_check = .ON;

            set_build_options(options, workspace);            
            compiler_begin_intercept(workspace);

            add_build_string("RELEASE_BUILD :: false;", workspace);            
            add_build_string("DEBUG_BUILD :: true;", workspace);            

        }

        else if build_release {
            print("\nBuilding GraphicsFromScratch: Release...\n"); 
            
            set_optimization(*options, .VERY_OPTIMIZED);            
            options.array_bounds_check = .OFF;
            options.null_pointer_check = .OFF;

            set_build_options(options, workspace);
            compiler_begin_intercept(workspace);            

            add_build_string("RELEASE_BUILD :: true;", workspace);            
            add_build_string("DEBUG_BUILD :: false;", workspace);            
        }
        
        // Starts compiling...
        add_build_file("code/graphicsFromScratch.jai", workspace);        
        compiler_end_intercept(workspace);                            
    }
}

#if OS == .WINDOWS {
    #import "Ico_File";
    #import "Windows_Resources";
}

#import "Basic";
#import "Compiler";
#import "File";
#import "File_Utilities";

#run build();