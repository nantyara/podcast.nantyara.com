ffmpeg -i ~/Desktop/なんちゃラジオ第467回.mp3 \
       -i $(pwd)/images/artwork.jpg \
       -map 0 \
       -map 1 \
       -c copy \
       -c:v:1 mjpeg \
       -id3v2_version 3 \
       -metadata title="第467回「締めくくり始めてく〜」" \
       -metadata genre="Podcast" \
       -metadata artist="なんちゃらアイドル" \
       -metadata album="なんちゃラジオ" \
       -metadata TIT3="年内最後のあおはる回っ" \
       ~/Desktop/467.mp3
