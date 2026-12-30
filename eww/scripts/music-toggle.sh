#!/bin/bash
# Switch the music widget between compact and big mode
if [ "$(eww get music_big)" = "true" ]; then eww update music_big=false; else eww update music_big=true; fi
