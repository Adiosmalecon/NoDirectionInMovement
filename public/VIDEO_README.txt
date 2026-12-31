Place your project video here as `project-video.mp4`.
The About section thumbnail opens this file in a fullscreen overlay.

Generate a dummy with ffmpeg:
  ffmpeg -f lavfi -i color=c=0x1a1a2e:s=1280x720:d=10 ^
    -f lavfi -i sine=frequency=440:duration=10 ^
    -vf "drawtext=text='Project video placeholder':fontcolor=white:fontsize=48:x=(w-text_w)/2:y=(h-text_h)/2" ^
    -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest -movflags +faststart ^
    public\project-video.mp4