#import "Basic";
#import "stb_image";
#import "Extensions/Linear";
#import "stb_image_write";

Pixel :: struct {
    x: s32;
    y: s32;
    r: u8;
    g: u8;
    b: u8;
}

main :: () {
    FILENAME :: "test.jpg";
    width, height, channelNo: s32;
    data := stbi_load(to_c_string(FILENAME), *width, *height, *channelNo, 3); // Fix Channel to 3 must fix
    if data == null {
        print("Failed Opening the file: % \n", FILENAME);
        return;
    }
    defer stbi_image_free(data);


    print("Width: %\nHeight: %\nChannel: %\n", width, height, channelNo);
    for y: 0..height - 1 {
        for x: 0..width - 1 {
            pixel := get_pixel_info(data, x, y, channelNo, width, height);
            pixel = quantize(pixel, 12);
            i: int = (y * width + x) * channelNo;
            data[i] = pixel.r;
            data[i + 1] = pixel.g;
            data[i + 2] = pixel.b;
        }
    }

    success := stbi_write_png("/storage/emulated/0/Music/output.png", width, height, channelNo, data, width * channelNo);
}

get_pixel_info :: (data: *u8, x: s32, y: s32, channelNo: s32, width: s32, height: s32) -> Pixel {
    if x < width && y < height && x >= 0 && y >= 0 {
        i: int = (y * width + x) * channelNo;
        r := data[i];
        g := data[i + 1];
        b := data[i + 2];
        return .{ x, y, r, g, b };
    } else {
        return .{ x, y, 0, 0, 0 };
    }
}

quantize :: (pixel: Pixel, level: u8) -> Pixel {
    changedPixel: Pixel;
    if (level - 1 == 0) {
        return pixel;
    }
    quant_interval := 255 / (level - 1);
    r := round(cast(float64) pixel.r / quant_interval) * quant_interval;
    g := round(cast(float64) pixel.g / quant_interval) * quant_interval;
    b := round(cast(float64) pixel.b / quant_interval) * quant_interval;
    changedPixel = .{ pixel.x, pixel.y, cast(u8) r, cast(u8) g, cast(u8) b };
    return changedPixel;
}
