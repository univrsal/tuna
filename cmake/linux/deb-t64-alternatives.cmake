# CPack post-build script: accept library packages with and without the "t64" suffix

# dpkg-shlibdeps records the package names of the build machine, but whether a library package
# has the "t64" suffix differs between Ubuntu releases. Rewrite "foot64 (>= 1)" to
# "foot64 (>= 1) | foo (>= 1)". Both names provide the same ABI on 64-bit architectures.

cmake_minimum_required(VERSION 3.19)

find_program(DPKG_DEB_EXECUTABLE dpkg-deb REQUIRED)

foreach(package IN LISTS CPACK_PACKAGE_FILES)
  if(NOT package MATCHES "\\.deb$")
    continue()
  endif()

  set(package_dir "${CPACK_TEMPORARY_DIRECTORY}/t64-repack")
  file(REMOVE_RECURSE "${package_dir}")

  execute_process(
    COMMAND "${DPKG_DEB_EXECUTABLE}" --raw-extract "${package}" "${package_dir}"
    COMMAND_ERROR_IS_FATAL ANY
  )

  file(READ "${package_dir}/DEBIAN/control" control)
  string(REGEX MATCH "(^|\n)Depends: [^\n]*" depends "${control}")
  string(
    REGEX REPLACE
    "([a-z0-9][a-z0-9+.-]*)t64( \\([^)]*\\))?"
    "\\1t64\\2 | \\1\\2"
    new_depends
    "${depends}"
  )

  if(NOT new_depends STREQUAL depends)
    string(REPLACE "${depends}" "${new_depends}" control "${control}")
    file(WRITE "${package_dir}/DEBIAN/control" "${control}")

    execute_process(
      COMMAND "${DPKG_DEB_EXECUTABLE}" --root-owner-group -Zgzip --build "${package_dir}" "${package}"
      COMMAND_ERROR_IS_FATAL ANY
    )
  endif()

  file(REMOVE_RECURSE "${package_dir}")
endforeach()
