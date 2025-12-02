#include <glib.h>
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char *argv[]) {
    printf("Hello from GLib Demo!\n");
    printf("GLib version: %d.%d.%d\n", 
           GLIB_MAJOR_VERSION, 
           GLIB_MINOR_VERSION, 
           GLIB_MICRO_VERSION);
    
    // Demonstrate GLib string utilities
    GString *str = g_string_new("Hello");
    g_string_append(str, " World");
    g_string_append_printf(str, " (from GLib %d.%d)", 
                           GLIB_MAJOR_VERSION, GLIB_MINOR_VERSION);
    
    printf("String: %s\n", str->str);
    printf("String length: %lu\n", (unsigned long)str->len);
    
    // Demonstrate GLib list
    GList *list = NULL;
    list = g_list_append(list, "Item 1");
    list = g_list_append(list, "Item 2");
    list = g_list_append(list, "Item 3");
    
    printf("List items:\n");
    for (GList *l = list; l != NULL; l = l->next) {
        printf("  - %s\n", (char *)l->data);
    }
    
    // Demonstrate GLib hash table
    GHashTable *hash = g_hash_table_new(g_str_hash, g_str_equal);
    g_hash_table_insert(hash, "key1", "value1");
    g_hash_table_insert(hash, "key2", "value2");
    g_hash_table_insert(hash, "key3", "value3");
    
    printf("Hash table entries:\n");
    GHashTableIter iter;
    gpointer key, value;
    g_hash_table_iter_init(&iter, hash);
    while (g_hash_table_iter_next(&iter, &key, &value)) {
        printf("  %s -> %s\n", (char *)key, (char *)value);
    }
    
    // Cleanup
    g_string_free(str, TRUE);
    g_list_free(list);
    g_hash_table_destroy(hash);
    
    printf("\nBuild completed successfully!\n");
    return 0;
}

