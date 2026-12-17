"""Apply the truck and helmet sticker treatment to Blender renders."""
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter

def sticker(source):
    im = Image.open(source).convert("RGBA")
    im = im.crop(im.getbbox())
    im.thumbnail((256, 256))
    icon = Image.new("RGBA", (320, 320))
    icon.paste(ImageEnhance.Brightness(im).enhance(1.11),
               ((320-im.width)//2, (312-im.height)//2))
    mask = icon.getchannel("A")
    result = Image.new("RGBA", icon.size)
    for color, radius, offset, blur in [
        ((51, 29, 18, 145), 16, 10, 7), ("#fff8df", 14, 0, 0), ("#563723", 5, 0, 0)
    ]:
        alpha = mask.filter(ImageFilter.MaxFilter(radius*2+1))
        layer = Image.new("RGBA", icon.size)
        layer.paste(color, (0, offset, 320, 320+offset), alpha.filter(ImageFilter.GaussianBlur(blur)))
        result.alpha_composite(layer)
    result.alpha_composite(icon)
    return result.resize((256, 256), Image.Resampling.LANCZOS)

for name in ("research", "rating", "guest", "record", "setting", "staff", "decor"):
    path = Path(".godot/menu_renders") / f"menu_{name}.png"
    sticker(path).save(Path("art/blender_ui") / path.name)

sticker(".godot/menu_renders/menu_hud.png").save("art/blender_ui/04_menu.png")
