if [[ -z $1 ]]; then
  echo "The video URL must be provided as input."
fi

until yt-dlp -P ~/Downloads --config-location ~/Projects/youtube-to-mp3/ $1; do
  echo "Download failed. Retrying in 3 seconds..."
  sleep 3
done

echo "Download succeeded."
