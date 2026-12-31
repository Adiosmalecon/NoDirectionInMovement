Audition audio assets
=====================

Place your audio files in this folder. The Audition component
(src/components/Audition.jsx) references them by these names by default.
Use .mp3 (or change the extensions in the SET_A / SET_B / START / END
constants at the top of Audition.jsx).

Required files:
  StartAudition.mp3    Fixed clip played when the audition starts.
  EndAudition.mp3      Fixed clip played when the 3-minute cap expires.

Set A (each clip max 2 seconds):
  a1.mp3
  a2.mp3
  a3.mp3

Set B (each clip max 2 seconds):
  b1.mp3
  b2.mp3
  b3.mp3

To add more clips, add files here and append their paths to SET_A / SET_B
in src/components/Audition.jsx.

To generate silent dummy files quickly (requires ffmpeg):
  ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 1 -c:a libmp3lame StartAudition.mp3
  ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 1 -c:a libmp3lame a1.mp3
  ... (repeat for each file)