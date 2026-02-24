# Image Setup Guide for VEER Author Website

## Required Images

The website needs the following images to look complete:

### 1. Book Cover Image
**File:** `images/veer-cover.png` (Already included)
- The VEER book title design
- Used in the hero section and book section

### 2. Author Photo
**File:** `images/author-photo.jpg`
- A professional photo of Samuel Bonney
- Recommended size: 500x500 pixels minimum
- The photo from the PDF promotional material can be used

## How to Extract the Author Photo from the PDF

The file `Samuel_Bonney_new_book_release.pdf` contains a professional promotional image with Samuel Bonney's photo. To extract it:

### Option 1: Using Adobe Acrobat
1. Open the PDF in Adobe Acrobat
2. Go to Tools > Export PDF > Image
3. Export as JPEG or PNG
4. Crop to get just the author's photo
5. Save as `images/author-photo.jpg`

### Option 2: Using an Online Tool
1. Go to https://www.ilovepdf.com/pdf_to_jpg or similar service
2. Upload `Samuel_Bonney_new_book_release.pdf`
3. Download the extracted image
4. Use an image editor to crop the author's photo
5. Save as `images/author-photo.jpg`

### Option 3: Using Python (if installed)
```python
from pdf2image import convert_from_path
from PIL import Image

# Convert PDF to images
images = convert_from_path('Samuel_Bonney_new_book_release.pdf')

# Save the first page
images[0].save('promo-image.jpg', 'JPEG')

# Then crop using an image editor
```

### Option 4: Screenshot Method
1. Open the PDF at 100% zoom
2. Take a screenshot of Samuel Bonney's photo area
3. Crop to just the headshot
4. Save as `images/author-photo.jpg`

## Recommended Image Specifications

### Author Photo
- **Format:** JPEG or PNG
- **Dimensions:** 500x500 pixels (square) for best display
- **Max file size:** Under 500KB for web performance
- **Content:** Head and shoulders, professional attire

### Book Cover
- **Format:** PNG (for transparency support)
- **Dimensions:** 600x900 pixels recommended
- **Max file size:** Under 1MB

## Fallback Behavior

If `images/author-photo.jpg` is not found, the website will display a placeholder with the initials "SB" in a gradient circle. This ensures the site remains functional even without the photo.

## Testing Images

After adding images, test the website by:
1. Opening `index.html` in a browser
2. Checking that images load correctly
3. Testing on mobile view (use browser developer tools)
4. Verifying images are responsive and don't stretch

## Image Optimization Tips

Before deploying, optimize images for web:

1. **Compress images:** Use tools like TinyPNG or ImageOptim
2. **Use appropriate formats:**
   - JPEG for photos
   - PNG for graphics with transparency
   - WebP for modern browsers (optional)
3. **Lazy loading:** Already implemented in the website
