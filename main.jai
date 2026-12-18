#import "Basic";
#import "stb_image";
#import "Extensions/Linear";
#import "stb_image_write";
#import "Srgb";

Img_Info :: struct {
    width: s32;
    height: s32;
    channelCount: s32;
}

Pixel :: struct {
    x: s32;
    y: s32;
    color: Precise_Color;
}

Precise_Color :: struct {
    r: float64;
    g: float64;
    b: float64;
}

main :: () {
    FILENAME :: "test.jpg";
    CHANNELS :: 3;
    width, height, channelNo: s32;
    data := stbi_load(to_c_string(FILENAME), *width, *height, *channelNo, CHANNELS); // Fix Channel to 3 must fix
    if data == null {
        print("Failed Opening the file: % \n", FILENAME);
        return;
    }
    defer stbi_image_free(data);
    img_info: Img_Info = .{ width, height, CHANNELS };


    prec_data := NewArray(width * height * 3, float64);
    defer free(prec_data.data);
    make_data_precise(data, prec_data.data, img_info);

    print("Width: %\nHeight: %\nChannel: %\n", width, height, channelNo);
    for y: 0..height - 1 {
        dir := ifx y % 2 == 0 then 1 else -1;
        for i: 0..width - 1 {
            x := ifx dir == 1 then i else width - 1 - i;
            // print("% % \n", x, y);
            pixel := data_to_pixel(prec_data.data, x, y, img_info);
            newpixel := quantize(pixel, 6);
            update_pixel(prec_data.data, newpixel, img_info);
            error: Precise_Color = .{ // Idk it is for formatter so it doesn;t clamp them into  a big line
                pixel.color.r - newpixel.color.r,
                pixel.color.g - newpixel.color.g,
                pixel.color.b - newpixel.color.b };
            spread_errors(prec_data.data, x, y, cast(s32) dir, error, img_info);
        }
    }

    prec_to_data(data, prec_data.data, img_info);
    success := stbi_write_png("/storage/emulated/0/output.png", width, height, channelNo, data, width * CHANNELS);
    if success == 0 {
        print("Error occured in writing the file. % \n", success);
    }
}

make_data_precise :: (data: *u8, prec_data: *float64, img_info: Img_Info) {
    for 0..img_info.width * img_info.height * 3 - 1 {
        prec_data[it] = srgb_to_linear(data[it] / 255.0);
    }
}

prec_to_data :: (data: *u8, prec_data: *float64, img_info: Img_Info) {
    for 0..img_info.width * img_info.height * 3 - 1 {
        prec_data[it] = round(prec_data[it]);
        prec_data[it] = clamp(prec_data[it], 0, 255);
        data[it] = cast(u8) prec_data[it];
    }
}

update_pixel :: (data: *float64, pixel: Pixel, img_info: Img_Info) {
    i: int = (pixel.y * img_info.width + pixel.x) * img_info.channelCount;
    data[i] = pixel.color.r;
    data[i + 1] = pixel.color.g;
    data[i + 2] = pixel.color.b;
}

add_err :: (data: *float64, x: s32, y: s32, err: Precise_Color, w: float64, info: Img_Info) {
    if x < 0 || x >= info.width || y >= info.height return;
    i := (y * info.width + x) * 3;
    data[i] += err.r * w;
    data[i + 1] += err.g * w;
    data[i + 2] += err.b * w;
}

spread_errors :: (data: *float64, x: s32, y: s32, dir: s32, error: Precise_Color, img_info: Img_Info) {
    // Right
    add_err(data, x + dir, y, error, 7.0 / 16.0, img_info);
    // Down
    add_err(data, x - dir, y + 1, error, 3.0 / 16.0, img_info);
    // Bottom Right
    add_err(data, x, y + 1, error, 5.0 / 16.0, img_info);
    // Bottom Left
    add_err(data, x + dir, y + 1, error, 1.0 / 16.0, img_info);

}

data_to_pixel :: (data: *float64, x: s32, y: s32, img_info: Img_Info) -> Pixel {
    if x < img_info.width && y < img_info.height && x >= 0 && y >= 0 {
        i: int = (y * img_info.width + x) * img_info.channelCount;
        r := data[i];
        g := data[i + 1];
        b := data[i + 2];

        r = clamp(r, 0, 1);
        g = clamp(g, 0, 1);
        b = clamp(b, 0, 1);
        return .{ x, y, .{ r, g, b } };
    } else {
        return .{ x, y, .{ 0, 0, 0 } };
    }
}

quantize :: (pixel: Pixel, level: u8) -> Pixel {
    changedPixel: Pixel;
    if (level - 1 == 0) {
        return pixel;
    }
    quant_interval := 255.0 / cast(float64) (level - 1);

    r := round(cast(float64) pixel.color.r / quant_interval) * quant_interval;
    g := round(cast(float64) pixel.color.g / quant_interval) * quant_interval;
    b := round(cast(float64) pixel.color.b / quant_interval) * quant_interval;
    changedPixel = .{ pixel.x, pixel.y, .{ r, g, b } };
    return changedPixel;
}
