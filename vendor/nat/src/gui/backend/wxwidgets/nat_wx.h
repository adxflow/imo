#ifndef NAT_WX_H
#define NAT_WX_H
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef int (*nat_click)(long long);
int nat_wx_create(int kind, int parent, const char *text, int width, int height,
                  long long event, long long activate_event, nat_click click, int expand);
int nat_wx_destroy(int handle);
int nat_wx_show(int handle);
int nat_wx_begin_update(int handle);
int nat_wx_end_update(int handle);
int nat_wx_menu_add_separator(int handle);
int nat_wx_message_dialog(int parent, const char* title, const char* text, int kind, int confirm);
const char* nat_wx_file_dialog(int parent, const char* title, const char* name, int mode);
int nat_wx_dialog_add_button(int handle, const char* text, int result);
int nat_wx_show_modal(int handle);
int nat_wx_end_modal(int handle, int result);
int nat_wx_run(int handle);
int nat_wx_stop(int handle);
int nat_wx_table_add_column(int handle, const char* title, int width, long long event);
int nat_wx_table_title(int handle, int column, const char* title);
int nat_wx_table_width(int handle, int column, int width);
int nat_wx_table_add(int handle, int count, const char* const* cells);
int nat_wx_table_remove(int handle, int row);
int nat_wx_table_row_background(int handle, int row, int red, int green, int blue);
int nat_wx_table_set_cell(int handle, int row, int column, const char* text);
const char* nat_wx_table_get_cell(int handle, int row, int column);
int nat_wx_table_row_count(int handle);
int nat_wx_table_column_count(int handle);
int nat_wx_table_clear(int handle);
int nat_wx_table_select(int handle, int index);
int nat_wx_table_selected(int handle);
int nat_wx_add_item(int handle, const char* text);
int nat_wx_clear_items(int handle);
int nat_wx_set_selected(int handle, int index);
int nat_wx_get_selected(int handle);
int nat_wx_set_checked(int handle, int checked);
int nat_wx_is_checked(int handle);
int nat_wx_set_minimum_size(int handle, int width, int height);
int nat_wx_set_expansion(int handle, int horizontal, int vertical);
int nat_wx_set_text_alignment(int handle, int alignment);
int nat_wx_button_set_icon(int handle, const void* data, size_t size);
int nat_wx_layout(int handle, int mode, int padding, int spacing, int columns);
int nat_wx_set_background(int handle, int red, int green, int blue);
int nat_wx_set_foreground(int handle, int red, int green, int blue);
int nat_wx_set_font_size(int handle, int size);
int nat_wx_set_font_weight(int handle, int weight);
int nat_wx_set_text(int handle, const char* text);
const char* nat_wx_get_text(int handle);
#ifdef __cplusplus
}
#endif
#endif
