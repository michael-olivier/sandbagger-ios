#!/bin/sh
# Run on a Mac after changing the app's pictures: makes smaller copies for the web preview.
set -e
cd "$(dirname "$0")/.."
from=Sandbagger/Assets.xcassets; to=web/assets
mkdir -p $to/avatars $to/drop
for f in $from/Avatars/*/*.jpg; do cp "$f" $to/avatars/; done
cp $from/SplashIcon.imageset/icon.png $to/logo-icon.png
cp $from/SplashName.imageset/name.png $to/logo-name.png
cp $from/ScoreIcons/substitute.imageset/substitute.svg $to/
cp Sandbagger/Lucide-LICENSE.txt Sandbagger/Fonts/Inter.ttf Sandbagger/Fonts/Inter-LICENSE.txt $to/
sips -s format jpeg -s formatOptions 70 --resampleWidth 804 $from/SplashPhoto.imageset/splash-green.jpg --out $to/splash.jpg >/dev/null
sips -s format jpeg -s formatOptions 75 --resampleWidth 1000 $from/CoursePhoto.imageset/course.jpg --out $to/course.jpg >/dev/null
sips --resampleWidth 512 $from/AppIcon.appiconset/icon.png --out $to/icon-512.png >/dev/null
sips --resampleWidth 180 $from/AppIcon.appiconset/icon.png --out $to/icon-180.png >/dev/null
sips -s format jpeg -s formatOptions 70 --resampleWidth 526 Sandbagger/BallDrop/*.jpg --out $to/drop >/dev/null
