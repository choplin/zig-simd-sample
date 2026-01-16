const std = @import("std");
const print = std.debug.print;
const microTimestamp = std.time.microTimestamp;

fn brighten(image: []u8) void {
    const vector_size = comptime std.simd.suggestVectorLength(u8);
    if (vector_size) |size| {
        brightenSIMD(image, size);
    } else {
        brightenNaive(image);
    }
}

fn brightenNaive(image: []u8) void {
    var idx: usize = 0;
    while (idx < image.len) : (idx += 4) {
        image.ptr[idx + 0] +|= 10;
        image.ptr[idx + 1] +|= 10;
        image.ptr[idx + 2] +|= 10;
    }
}

fn brightenSIMDSimple(image: []u8) void {
    var idx: usize = 0;
    const add_vec = @Vector(4, u8){ 10, 10, 10, 0 };
    while (idx < image.len) : (idx += 4) {
        const image_vec = @Vector(4, u8){ image[idx + 0], image[idx + 1], image[idx + 2], image[idx + 3] };
        const result_vec = image_vec +| add_vec;
        comptime var i: usize = 0;
        inline while (i < 4) : (i += 1) {
            image[idx + i] = result_vec[i];
        }
    }
}

fn brightenSIMDSimple2(image: []u8) void {
    var idx: usize = 0;
    const add_vec = @Vector(4, u8){ 10, 10, 10, 0 };
    while (idx < image.len) : (idx += 4) {
        const image_vec: @Vector(4, u8) = image[idx..][0..4].*;
        const result_vec = image_vec +| add_vec;
        comptime var i: usize = 0;
        inline while (i < 4) : (i += 1) {
            image[idx + i] = result_vec[i];
        }
    }
}

fn brightenSIMDBulk(image: []u8) void {
    var idx: usize = 0;
    const add_vec: @Vector(16, u8) = [_]u8{ 10, 10, 10, 0 } ** 4;
    while (idx < image.len) : (idx += 16) {
        const image_vec: @Vector(16, u8) = image[idx..][0..16].*;
        const result_vec = image_vec +| add_vec;
        image[idx..][0..16].* = result_vec;
    }
}

fn brightenSIMD(image: []u8, comptime vector_size: usize) void {
    var idx: usize = 0;
    const repeat_count = @divExact(vector_size, 4);
    const add_vec: @Vector(vector_size, u8) = [_]u8{ 10, 10, 10, 0 } ** repeat_count;
    const loop_max = image.len -| vector_size;
    while (idx < loop_max) : (idx += vector_size) {
        const image_vec: @Vector(vector_size, u8) = image[idx..][0..vector_size].*;
        const result_vec = image_vec +| add_vec;

        comptime var i: usize = 0;
        inline while (i < vector_size) : (i += 1) {
            image[idx + i] = result_vec[i];
        }
    }

    const add_vec4 = @Vector(4, u8){ 10, 10, 10, 0 };
    while (idx + 3 < image.len) : (idx += 4) {
        const image_vec: @Vector(4, u8) = image[idx..][0..4].*;
        const result_vec = image_vec +| add_vec4;

        comptime var i: usize = 0;
        inline while (i < 4) : (i += 1) {
            image[idx + i] = result_vec[i];
        }
    }
}

fn benchmark(comptime width: usize, comptime height: usize, comptime num_loop: usize, comptime func: fn (image: []u8) void, comptime name: []const u8) void {
    const size = width * height * 4;
    var image: [size]u8 = [_]u8{0} ** size;
    var cnt: usize = 0;
    const start = microTimestamp();
    while (cnt < num_loop) : (cnt += 1) {
        func(&image);
    }
    const stop = microTimestamp();
    const duration: f64 = @floatFromInt(stop - start);
    const call_duration: f64 = duration / @as(f64, @floatFromInt(num_loop));
    print("{s}: {d} times loop took {d}us, us/call={d}ns\n", .{ name, num_loop, duration, call_duration });
}

pub fn main() !void {
    print("suggestVectorSize: {?d}\n", .{std.simd.suggestVectorLength(u8)});
    const width = 1920;
    const height = 1080;
    const num_loop = 1000;
    benchmark(width, height, num_loop, brightenNaive, "brightenNaive");
    // benchmark(width, height, num_loop, brightenSIMDSimple, "brightenSIMDSimple");
    // benchmark(width, height, num_loop, brightenSIMDSimple2, "brightenSIMDSimple2");
    benchmark(width, height, num_loop, brightenSIMDBulk, "brightenSIMDBulk");
    // benchmark(width, height, num_loop, brighten, "brighten");
}
