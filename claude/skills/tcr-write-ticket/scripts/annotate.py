"""Annotate a screenshot from a JSON spec.

Usage: python3 -I annotate.py spec.json

{
  "input": "/abs/path/source.png",
  "output": "/abs/path/annotated.png",
  "ops": [
    {"op": "cover",  "box": [x1, y1, x2, y2], "color": "#ffffff"},
    {"op": "box",    "box": [x1, y1, x2, y2]},
    {"op": "strike", "from": [x1, y], "to": [x2, y]},
    {"op": "text",   "at": [x, y], "text": "Mark as rejected", "color": "#7c3aed", "size": 14},
    {"op": "label",  "at": [x, y], "text": "Option A: ..."}
  ]
}

cover paints over old pixels, box and strike draw in red, text draws plain text,
label draws bold red text on a white background (captions, notes).
"""
import json
import sys

from PIL import Image, ImageDraw, ImageFont

RED = '#dc2626'
FONT_DIRECTORY = '/System/Library/Fonts/Supplemental/'


def load_font(*, bold, size):
    try:
        return ImageFont.truetype(FONT_DIRECTORY + ('Arial Bold.ttf' if bold else 'Arial.ttf'), size)
    except OSError:
        return ImageFont.load_default(size)


def apply(draw, operation):
    kind = operation['op']
    if kind == 'cover':
        draw.rectangle(operation['box'], fill=operation.get('color', '#ffffff'))
    elif kind == 'box':
        draw.rounded_rectangle(operation['box'], radius=10, outline=operation.get('color', RED), width=3)
    elif kind == 'strike':
        draw.line([*operation['from'], *operation['to']], fill=operation.get('color', RED), width=3)
    elif kind == 'text':
        font = load_font(bold=operation.get('bold', False), size=operation.get('size', 14))
        draw.text(operation['at'], operation['text'], font=font, fill=operation.get('color', '#282828'))
    elif kind == 'label':
        font = load_font(bold=True, size=operation.get('size', 15))
        left, top, right, bottom = draw.textbbox(operation['at'], operation['text'], font=font)
        draw.rectangle((left - 4, top - 3, right + 4, bottom + 3), fill='#ffffff')
        draw.text(operation['at'], operation['text'], font=font, fill=operation.get('color', RED))
    else:
        raise ValueError(f'unknown op: {kind}')


def main():
    with open(sys.argv[1]) as file:
        spec = json.load(file)
    image = Image.open(spec['input']).convert('RGBA')
    draw = ImageDraw.Draw(image)
    for operation in spec['ops']:
        apply(draw, operation)
    image.save(spec['output'])
    print(spec['output'])


if __name__ == '__main__':
    main()
