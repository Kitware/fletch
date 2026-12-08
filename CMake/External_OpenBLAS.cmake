
if (WIN32)

  # Prebuilt release binaries (see fletch-tarballs.cmake). Headers go under
  # include/openblas, where they cannot shadow another package's lapack.h,
  # and the import library is also installed as openblas.lib, the name
  # FindOpenBLAS (fletch's and PyTorch's) looks for; the DLL keeps the name
  # the import library refers to.
  set(_ob_src ${fletch_BUILD_PREFIX}/src/OpenBLAS)
  set(_ob_dst ${fletch_BUILD_INSTALL_PREFIX})
  ExternalProject_Add(OpenBLAS
    URL ${OpenBLAS_url}
    URL_MD5 ${OpenBLAS_md5}
    DEPENDS ${OpenBLAS_DEPENDS}
    ${COMMON_EP_ARGS}
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND
      ${CMAKE_COMMAND} -E make_directory ${_ob_dst}/bin ${_ob_dst}/lib ${_ob_dst}/include/openblas
    COMMAND ${CMAKE_COMMAND} -E copy ${_ob_src}/bin/libopenblas.dll ${_ob_dst}/bin/
    COMMAND ${CMAKE_COMMAND} -E copy ${_ob_src}/lib/libopenblas.lib ${_ob_dst}/lib/
    COMMAND ${CMAKE_COMMAND} -E copy ${_ob_src}/lib/libopenblas.lib ${_ob_dst}/lib/openblas.lib
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${_ob_src}/include ${_ob_dst}/include/openblas
    )

else()

  # Default linux install process for LevelDB
  Fletch_Require_Make()

  set(OpenBLAS_BUILD_DIR
    ${fletch_BUILD_PREFIX}/src/OpenBLAS
    )

  # Add a patch if one exists for the requested version
  set(OpenBLAS_patch ${fletch_SOURCE_DIR}/Patches/OpenBLAS/${OpenBLAS_version})
  if (EXISTS ${OpenBLAS_patch})
    set(OpenBLAS_PATCH_COMMAND ${CMAKE_COMMAND}
      -DOpenBLAS_patch:PATH=${OpenBLAS_patch}
      -DOpenBLAS_source:PATH=${fletch_BUILD_PREFIX}/src/OpenBLAS
      -P ${OpenBLAS_patch}/Patch.cmake
      )
  elseif()
    set(OpenBLAS_PATCH_COMMAND "")
  endif()

  set(OpenBLAS_ENV DYNAMIC_ARCH=1 NO_AFFINITY=1 TARGET=GENERIC NUM_THREADS=32)

  ExternalProject_Add(OpenBLAS
    URL ${OpenBLAS_url}
    URL_MD5 ${OpenBLAS_md5}
    DEPENDS ${OpenBLAS_DEPENDS}
    ${COMMON_EP_ARGS}
    PATCH_COMMAND ${OpenBLAS_PATCH_COMMAND}
    CONFIGURE_COMMAND ""
    BUILD_IN_SOURCE 1
    # USE_OPENMP=1: PyTorch (and other consumers) parallelize their CPU ops
    # with OpenMP and call BLAS from inside those parallel regions. A pthreads
    # OpenBLAS then starts its own thread pool on every call ("Detect OpenMP
    # Loop and this application may hang"), oversubscribing the CPU. The
    # OpenMP build shares the caller's libgomp pool instead.
    BUILD_COMMAND ${OpenBLAS_ENV} ${MAKE_EXECUTABLE} USE_OPENMP=1
    INSTALL_COMMAND
    ${MAKE_EXECUTABLE} PREFIX=${fletch_BUILD_INSTALL_PREFIX} install
    )
endif()

fletch_external_project_force_install(PACKAGE OpenBLAS)

set(OpenBLAS_ROOT ${fletch_BUILD_INSTALL_PREFIX} CACHE STRING "")

file(APPEND ${fletch_CONFIG_INPUT} "
########################################
# OpenBLAS
########################################
set(OpenBLAS_ROOT    \${fletch_ROOT})
")
