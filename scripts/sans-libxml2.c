/*
 * sans-libxml2.c - remplace libxml2 pour les executables statiques.
 *
 * libcob (GnuCOBOL) reference libxml2 pour l'instruction XML GENERATE,
 * que le batch n'utilise pas. Lier libxml2 en statique tirerait ICU
 * (plus de 30 Mo par programme) : ces fonctions vides suffisent, et un
 * appel inattendu s'arrete proprement au lieu de produire un faux XML.
 */
#include <stdio.h>
#include <stdlib.h>

static void absent(const char *f)
{
    fprintf(stderr, "libxml2 absente de cet executable (%s)\n", f);
    exit(16);
}

void xmlCheckVersion(int v) { (void) v; }
void xmlCleanupParser(void) { }
void (*xmlFree)(void *) = free;

#define ABSENT(f) void *f(void) { absent(#f); return NULL; }
ABSENT(xmlBufferContent)  ABSENT(xmlBufferCreate)     ABSENT(xmlBufferFree)
ABSENT(xmlBufferLength)   ABSENT(xmlBufferWriteChar)  ABSENT(xmlCharStrdup)
ABSENT(xmlCharStrndup)    ABSENT(xmlFreeTextWriter)   ABSENT(xmlFreeURI)
ABSENT(xmlNewTextWriterMemory) ABSENT(xmlParseURI)    ABSENT(xmlStrcat)
ABSENT(xmlStrdup)         ABSENT(xmlTextWriterEndDocument)
ABSENT(xmlTextWriterEndElement) ABSENT(xmlTextWriterStartDocument)
ABSENT(xmlTextWriterStartElementNS) ABSENT(xmlTextWriterWriteAttribute)
ABSENT(xmlTextWriterWriteString)
