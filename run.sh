if [[ -z $1 ]]; then
  echo "The video URL must be provided as input."
fi

yt-dlp -P /home/dylan/Downloads --config-location ./ $1
