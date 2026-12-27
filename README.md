# Lichen Build Server

A modular, and extensible build system for binary-release package managers.

Development is now continued on Github due to Codeberg's unusably low speeds and uptime (yes, somehow Github is better)

## OUTLINE: Branch: modular_refactor

Main Goals:

 - Move packing step to repository. This should be writable by the user, with a possible default module existing in the build server
 - Release style should be changeable, rolling or point/lock style. There should be a mode to autonomously run 24/7, and update packages as new tags are released.
 - As a part of the autonomous build setting, there should be package test cases (or a configurable test harness for user) that can flag broken packages (missing new dep, etc...)
 - Clean the code (a lot)

Nice to Haves:

 - Automatically open log file upon package failing.
 - Handle multi-threading better (package locking).