# Shared by editor.sh and play.sh: finds the project and the fast graphics chip.
ENGINE_ROOT=$(cd "$(dirname "$0")" && pwd)
name=${1:-spark-hunt}
case $name in
  /*) ENGINE_PROJECT=${name%/} ;;
  */*) ENGINE_PROJECT=$PWD/${name%/} ;;
  *) ENGINE_PROJECT=$ENGINE_ROOT/projects/$name ;;
esac
[ -x "$ENGINE_ROOT/arc/arc" ] || make -j4 -C "$ENGINE_ROOT/arc" release || { echo "Arc could not be built. Install gcc, make and libffi first, see README.md."; exit 1; }
nvidia=/usr/share/glvnd/egl_vendor.d/10_nvidia.json
if [ "$GPU" != slow ] && [ -e /proc/driver/nvidia/version ] && [ -e $nvidia ]; then
  export __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia __EGL_VENDOR_LIBRARY_FILENAMES=$nvidia
fi
export ENGINE_ROOT ENGINE_PROJECT SDL_VIDEO_WAYLAND_WMCLASS=arcade SDL_VIDEO_X11_WMCLASS=arcade
