find_package(PostgreSQL REQUIRED)
target_include_directories(${LF_MAIN_TARGET} PRIVATE ${PostgreSQL_INCLUDE_DIRS})
target_link_libraries(${LF_MAIN_TARGET} PRIVATE ${PostgreSQL_LIBRARIES})
