const std = @import("std");
const sdl = @import("sdl3");

const Vertex = struct {
    x: f32,
    y: f32,
    z: f32,
    r: f32,
    g: f32,
    b: f32,
    a: f32,
};

const vertices = [_]Vertex{ 
    .{.x = 0, .y = 0.5, .z = 0, .r = 1, .g = 0, .b = 0, .a = 1},
    .{.x = -0.5, .y = -0.5, .z = 0, .r = 0, .g = 1, .b = 0, .a = 1},
    .{.x = 0.5, .y = -0.5, .z = 0, .r = 0, .g = 0, .b = 1, .a = 1},
};

pub fn main() !void{
    std.debug.print("Great Start!\n", .{});

    defer sdl.shutdown();


    // initialization !~


    // main init !~
    const initFlags = sdl.InitFlags{.video = true};
    try sdl.init(initFlags);
    defer sdl.quit(initFlags);

    try sdl.ttf.init();
    defer sdl.ttf.quit();

    const winHeight = 420;
    const winWidth = 640;
    const window = try sdl.video.Window.init("SDL ZIG TEST", winWidth, winHeight, .{.resizable = true});
    defer window.deinit();

    const device = try sdl.gpu.Device.init(sdl.gpu.ShaderFormatFlags{.spirv = true}, true, null);
    try device.claimWindow(window);
    try device.setSwapchainParameters(window, .sdr, .mailbox);
    defer device.deinit();
    // ~!

    // buffers init !~
    const bufInfo: sdl.gpu.BufferCreateInfo = .{.size = @sizeOf([3]Vertex), .usage = .{ .vertex = true }};
    const vertexBuffer = try device.createBuffer(bufInfo);
    defer device.releaseBuffer(vertexBuffer);

    const transferInfo: sdl.gpu.TransferBufferCreateInfo = .{.size = @sizeOf([3]Vertex), .usage = .upload};
    const transferBuffer = try device.createTransferBuffer(transferInfo);
    defer device.releaseTransferBuffer(transferBuffer);

    var data: [*]Vertex = @alignCast(@ptrCast(try device.mapTransferBuffer(transferBuffer, false)));
    data[0] = vertices[0];
    data[1] = vertices[1];
    data[2] = vertices[2];

    device.unmapTransferBuffer(transferBuffer);
    // ~!


    // shaders !~
    const allocator = std.heap.page_allocator;

    const vertexCode = try std.fs.cwd().readFileAlloc(allocator, "shaders/vertex.spv", 1024 * 1024);
    defer allocator.free(vertexCode);

    const vertexInfo: sdl.gpu.ShaderCreateInfo = .{
        .code = vertexCode,
        .entry_point = "main",
        .format = .{ .spirv = true },
        .stage = .vertex,
        .num_samplers = 0,
        .num_storage_buffers = 0,
        .num_storage_textures = 0,
        .num_uniform_buffers = 0,
    };
    const vertexShader = try device.createShader(vertexInfo);
    defer device.releaseShader(vertexShader);

    const fragmentCode = try std.fs.cwd().readFileAlloc(allocator, "shaders/fragment.spv", 1024 * 1024);
    defer allocator.free(fragmentCode);

    const fragmentInfo: sdl.gpu.ShaderCreateInfo = .{
        .code = fragmentCode,
        .entry_point = "main",
        .format = .{ .spirv = true },
        .stage = .fragment,
        .num_samplers = 0,
        .num_storage_buffers = 0,
        .num_storage_textures = 0,
        .num_uniform_buffers = 0,
    };
    const fragmentShader = try device.createShader(fragmentInfo);
    defer device.releaseShader(fragmentShader);
    // ~!

    // pipeline stuff !~
    var pipelineInfo: sdl.gpu.GraphicsPipelineCreateInfo = .{
        .vertex_shader = vertexShader,
        .fragment_shader = fragmentShader,
    };

    pipelineInfo.vertex_shader = vertexShader;
    pipelineInfo.fragment_shader = fragmentShader;
    pipelineInfo.primitive_type = .triangle_list;

    const vertexBufferDescriptions = [1]sdl.gpu.VertexBufferDescription{
        .{
            .slot = 0,
            .input_rate = .vertex,
            .instance_step_rate = 0,
            .pitch = @sizeOf(Vertex),
        }
    };
    
    pipelineInfo.vertex_input_state.vertex_buffer_descriptions = &vertexBufferDescriptions;
    
    const vertexAttributes = [2]sdl.gpu.VertexAttribute{
        .{
            .buffer_slot = 0,
            .location = 0,
            .format = .f32x3,
            .offset = 0,
        },
        .{
            .buffer_slot = 0,
            .location = 1,
            .format = .f32x4,
            .offset = @sizeOf(f32) * 3,
        },
    };

    pipelineInfo.vertex_input_state.vertex_attributes = &vertexAttributes;

    const colorTargetDescriptions = [1]sdl.gpu.ColorTargetDescription{
        .{
            .format = try device.getSwapchainTextureFormat(window),
        }
    };

    pipelineInfo.target_info.color_target_descriptions = &colorTargetDescriptions;

    const graphicsPipeline = try device.createGraphicsPipeline(pipelineInfo);
    defer device.releaseGraphicsPipeline(graphicsPipeline);
    // ~!


    // var textEngine = try sdl.ttf.GpuTextEngine.init(device);
    // defer textEngine.deinit();
    //
    // const ttfFont = try sdl.ttf.Font.init("resources/fonts/Mono.ttf", 18);
    // defer ttfFont.deinit();

    var fpsCapper = sdl.extras.FramerateCapper(f32){.mode = .unlimited};

    // const fpsText = try sdl.ttf.Text.init(.{.value = textEngine.value}, ttfFont, "");

    // var textEngine = try sdl.ttf.RendererTextEngine.init(renderer);
    // defer textEngine.deinit();
    //
    //
    //
    // // var fpsCapper = sdl.extras.FramerateCapper(f32){.mode = .{.limited = 60}};
    // var fpsCapper = sdl.extras.FramerateCapper(f32){.mode = .{.limited = 120}};
    //
    // // const text = "penis";
    // const textToDraw = try sdl.ttf.Text.init(.{.value = textEngine.value}, ttfFont, "");
    // defer textToDraw.deinit();
    //
    var fps: f32 = undefined;
    // var fpsbuf: [64]u8 = undefined;
    // var fpsu8: [64] u8 = undefined;
    // ~!

    // const rectangle = sdl.rect.FRect{.x = 0, .y = 0, .h = 50, .w = 100};

    var quit = false;


    while (!quit){
        const deltaTime = fpsCapper.delay();
        fps = 1 / deltaTime;
        std.debug.print("{d}\n", .{fps});
        // const fpsu8 = try std.fmt.bufPrint(&fpsbuf, "{d}", .{fps});
        // try fpsText.setString(fpsu8);
        
        var commandBuffer = try device.acquireCommandBuffer();
        const copyPass = commandBuffer.beginCopyPass();
        // copyPass.bufferToBuffer(sdl.gpu.TransferBufferLocation{.transfer_buffer = transferBuffer, .offset = 0}, sdl.gpu.BufferLocation{.buffer = vertexBuffer}, vertices.len, true);
        const location = sdl.gpu.TransferBufferLocation{
            .transfer_buffer = transferBuffer,
            .offset = 0,
        };
        const region = sdl.gpu.BufferRegion{
            .buffer = vertexBuffer,
            .size = @sizeOf([3]Vertex),
            .offset = 0,
        };
        copyPass.uploadToBuffer(location, region, true);
        copyPass.end();


        const commandBufferStruct = try commandBuffer.waitAndAcquireSwapchainTexture(window);

        if (commandBufferStruct.@"0" == null){
            try commandBuffer.submit();
            continue;
        }

        const colorTargetInfo  = [_]sdl.gpu.ColorTargetInfo{ .{.clear_color = .{.a = 1, .r = 30.0/255.0, .g = 30.0/255.0, .b = 30.0/255.0}, .texture = commandBufferStruct.@"0".?} };


        // const textPrimitive = if (sdl.ttf.getGpuTextDrawData(fpsText) != null) sdl.ttf.getGpuTextDrawData(fpsText);


        var rendPass = commandBuffer.beginRenderPass(&colorTargetInfo, null);

        rendPass.bindGraphicsPipeline(graphicsPipeline);

        const bufferBindings = [1]sdl.gpu.BufferBinding{
            .{
                .buffer = vertexBuffer,
                .offset = 0,
            }
        };

        rendPass.bindVertexBuffers(0, &bufferBindings);

        rendPass.drawPrimitives(3, 1, 0, 0);

        

        rendPass.end();
        try commandBuffer.submit();

        // events !~
        while (sdl.events.poll()) |event|{
            switch (event) {
                .quit => quit = true,
                .terminating => quit = true,
                else => {}
            }
        }
        // ~!


        // try renderer.setDrawColor(.{.a = 255, .b = 30, .g = 30, .r = 30});
        // try renderer.clear();
        //
        //
        // // vertex stuff !~
        //
        // try renderer.setDrawColor(.{.a = sdl.pixels.alpha_opaque, .r = 0, .g = 0, .b = 0});
        //
        // var vertices: [4]sdl.render.Vertex = undefined;
        //
        // vertices[0].position = sdl.rect.FPoint{.x = winWidth / 4, .y = winHeight / 4};
        // vertices[0].color = sdl.pixels.FColor{.a = 1, .r = 1, .g = 0, .b = 0};
        //
        // vertices[1].position = sdl.rect.FPoint{.x = winWidth / 4, .y = winHeight / 4 * 3};
        // vertices[1].color = sdl.pixels.FColor{.a = 1, .r = 0, .g = 1, .b = 0};
        //
        // vertices[2].position = sdl.rect.FPoint{.x = winWidth / 4 * 3, .y = winHeight / 4 * 3};
        // vertices[2].color = sdl.pixels.FColor{.a = 1, .r = 0, .g = 0, .b = 1};
        //
        // vertices[3].position = sdl.rect.FPoint{.x = vertices[0].position.x * 3, .y = vertices[0].position.y};
        // vertices[3].color = sdl.pixels.FColor{.a = 1, .r = 1, .g = 0, .b = 1};
        //
        //
        // const indices = [_]i32{0, 1, 2, 2, 3, 0};
        // try renderer.renderGeometry(null, &vertices, &indices);
        //
        // // ~!
        //
        //
        // try renderer.setDrawColor(.{.a = 255, .r = 255, .g = 0 , .b = 0});
        // try renderer.renderFillRect(rectangle);
        //
        //
        // try sdl.ttf.drawRendererText(textToDraw, 0, 0);
        //
        // try renderer.present();
        //
    }else std.debug.print("Excelent Finish!\n", .{});
}
