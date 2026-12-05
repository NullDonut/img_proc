#import "Basic";
#import "stb_image";
#import "Extensions/Io";

Pixel :: struct {
    x: s32;
    y: s32;
    r: s32;
    g: s32;
    b: s32;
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
    pixel := get_pixel_info(data, 20, 20, channelNo, width);
    print("%\n", pixel);
}

get_pixel_info :: (data: *u8, x: s32, y: s32, channelNo: s32, width: s32) -> Pixel {
    i: int = (y * width + x) * channelNo;
    r := data[i];
    g := data[i + 1];
    b := data[i + 2];
    return .{ x, y, r, g, b };
}
