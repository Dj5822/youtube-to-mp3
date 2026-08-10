if [[ -z $1 ]]; then
  echo "The video URL must be provided as input."
fi

yt-dlp -P ~/Downloads --config-location ~/Projects/youtube-to-mp3/ $1
