#!/bin/env/bash
set -e

# Needed so that sfpi can be invoked at build time to generate object files
# sfpi links libmpc.so at runtime
export LD_LIBRARY_PATH=$PREFIX/lib

# Avoid overloading build machine processors and memory
export NUM_PROCS=$((CPU_COUNT / 2))

# Needed by python setup.py
export TT_FROM_PRECOMPILED_DIR=$SRC_DIR

cmake \
  $CMAKE_ARGS \
  -G Ninja \
  -S $SRC_DIR \
  -B $SRC_DIR/build \
  -DCMAKE_BUILD_TYPE=Release \
  -DENABLE_DISTRIBUTED=OFF \
  -DTT_BUILD_TRACY_WASM_VIEWER=OFF \
  -DCMAKE_COMPILE_WARNING_AS_ERROR=OFF \
  -DCMAKE_SKIP_INSTALL_RPATH=ON

cmake --build $SRC_DIR/build --parallel $NUM_PROCS

cmake --install $SRC_DIR/build

# Warning - HACK!
# Create both lib directories
mkdir -p $SRC_DIR/build/lib
mkdir -p $SRC_DIR/build/lib64

echo "ONE"
ls $PREFIX/lib/

echo "TWO"
ls $SRC_DIR/build/lib/ || true

echo "THREE"
ls $SRC_DIR/build/lib64/ || true

# setup.py (TT_FROM_PRECOMPILED_DIR mode) picks these up from build/lib or
# build/lib64, depending on the build host's distro.
for pattern in _ttnn.so _ttnncpp.so libtt_metal.so "libtt-umd.so*" libtt_stl.so "libtracy.so*"; do
  for f in $PREFIX/lib/$pattern; do
    [ -e "$f" ] || continue
    cp -P "$f" $SRC_DIR/build/lib/
    cp -P "$f" $SRC_DIR/build/lib64/
  done
done

echo "Starting pip install"

# The release tarball has no .git, so setuptools_scm cannot derive the version
export SETUPTOOLS_SCM_PRETEND_VERSION=$PKG_VERSION

pip install --no-deps $SRC_DIR
