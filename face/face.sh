#!/bin/bash
# face.sh - print the cat's face for a mood, e.g. ./face.sh tired
mood=${1:-happy}

case "$mood" in
  happy)    face="=^.^=";     color=32 ;;   # green
  tired)    face="=-.-=";     color=33 ;;   # yellow
  hungry)   face="=o.o= ~";   color=33 ;;   # yellow
  feverish) face="=>.<= '";   color=31 ;;   # red
  scared)   face="=O.O= !";   color=35 ;;   # magenta
  worried)  face="=._.= ?";   color=36 ;;   # cyan
  sleeping) face="=u.u= zZ";  color=34 ;;   # blue
  *)        face="=?.?=";     color=37 ;;   # unknown mood
esac

printf '\033[%sm%s\033[0m\n' "$color" "$face"
