ffmpeg -i ~/Desktop/なんちゃラジオ第466回.mp3 \
       -i $(pwd)/images/artwork.jpg \
       -map 0 \
       -map 1 \
       -c copy \
       -c:v:1 mjpeg \
       -id3v2_version 3 \
       -metadata title="第466回「音楽は魔法か魔法じゃないか」" \
       -metadata genre="Podcast" \
       -metadata artist="なんちゃらアイドル" \
       -metadata album="なんちゃラジオ" \
       -metadata TIT3="スピっちゃった" \
       ~/Desktop/466.mp3
