#import "Basic";
#import "stb_image";
#import "Extensions/Linear";
#import "stb_image_write";

Color :: struct {
    r: u8;
    g: u8;
    b: u8;
}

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
    width, height, channelNo: s32;
    data := stbi_load(to_c_string(FILENAME), *width, *height, *channelNo, 3); // Fix Channel to 3 must fix
    if data == null {
        print("Failed Opening the file: % \n", FILENAME);
        return;
    }
    defer stbi_image_free(data);
    img_info: Img_Info = .{ width, height, channelNo };


    prec_data := NewArray(width * height * 3, float64);
    defer free(prec_data.data);
    make_data_precise(data, prec_data.data, img_info);

    print("Width: %\nHeight: %\nChannel: %\n", width, height, channelNo);
    for y: 0..height - 1 {
        for x: 0..width - 1 {
            // print("% % \n", x, y);
            pixel := data_to_pixel(prec_data.data, x, y, img_info);
            newpixel := quantize(pixel, 4);
            update_pixel(prec_data.data, newpixel, img_info);
            error: Precise_Color = .{ // Idk it is for formatter so it doesn;t clamp them into  a big line
                pixel.color.r - newpixel.color.r,
                pixel.color.g - newpixel.color.g,
                pixel.color.b - newpixel.color.b };
            spread_errors(prec_data.data, newpixel, error, img_info);
        }
    }

    prec_to_data(data, prec_data.data, img_info);
    success := stbi_write_png("/storage/emulated/0/Music/output.png", width, height, channelNo, data, width * channelNo);
    if success == 0 {
        print("Error occured in writing the file. % \n", success);
    }
}

make_data_precise :: (data: *u8, prec_data: *float64, img_info: Img_Info) {
    for 0..img_info.width * img_info.height * 3 - 1 {
        prec_data[it] = cast(float64) data[it];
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

spread_errors :: (data: *float64, pixel: Pixel, error: Precise_Color, img_info: Img_Info) {
    // Right
    if pixel.x < img_info.width - 1 {
        i: int = (pixel.y * img_info.width + pixel.x + 1) * img_info.channelCount;
        data[i] += error.r * (7.0 / 16.0);
        data[i + 1] += error.g * (7.0 / 16.0);
        data[i + 2] += error.b * (7.0 / 16.0);
    }
    // Down
    if pixel.y < img_info.height - 1 {
        i: int = ((pixel.y + 1) * img_info.width + pixel.x) * img_info.channelCount;
        data[i] += error.r * (5.0 / 16.0);
        data[i + 1] += error.g * (5.0 / 16.0);
        data[i + 2] += error.b * (5.0 / 16.0);
    }

    // Bottom Right
    if pixel.x < img_info.width - 1 && pixel.y < img_info.height - 1 {
        i: int = ((pixel.y + 1) * img_info.width + (pixel.x + 1)) * img_info.channelCount;
        data[i] += error.r * (1.0 / 16.0);
        data[i + 1] += error.g * (1.0 / 16.0);
        data[i + 2] += error.b * (1.0 / 16.0);
    }

    // Bottom Left
    if pixel.x > 0 && pixel.y < img_info.height - 1 {
        i: int = ((pixel.y + 1) * img_info.width + (pixel.x - 1)) * img_info.channelCount;
        data[i] += error.r * (3.0 / 16.0);
        data[i + 1] += error.g * (3.0 / 16.0);
        data[i + 2] += error.b * (3.0 / 16.0);

    }

}

data_to_pixel :: (data: *float64, x: s32, y: s32, img_info: Img_Info) -> Pixel {
    if x < img_info.width && y < img_info.height && x >= 0 && y >= 0 {
        i: int = (y * img_info.width + x) * img_info.channelCount;
        r := data[i];
        g := data[i + 1];
        b := data[i + 2];

        r = clamp(r, 0, 255);
        g = clamp(g, 0, 255);
        b = clamp(b, 0, 255);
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
