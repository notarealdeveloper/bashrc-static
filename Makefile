.PHONY: help install develop
.NOTPARALLEL:

help:
	@printf '%s\n' 'make install  Copy bashrc to ~/.bashrc' \
		'make develop  Link ~/.bashrc to this checkout' \
		'Both save an existing ~/.bashrc to ~/.bashrc.old before replacing it.'

# Stage in HOME so each move replaces the destination atomically.
install develop: bashrc
	@set -eu; \
	case "$${HOME:-}" in \
		/*) ;; \
		*) printf '%s\n' 'HOME must be an absolute path' >&2; exit 1 ;; \
	esac; \
	src=$$(pwd -P)/bashrc; \
	rc=$$HOME/.bashrc; \
	backup=$$rc.old; \
	stage=$$HOME/.bashrc-static.lock; \
	umask 077; \
	mkdir "$$stage"; \
	trap 'rm -f "$$stage/new" "$$stage/old"; rmdir "$$stage"' 0; \
	trap 'exit 1' HUP INT TERM; \
	if [ -d "$$rc" ] || [ -d "$$backup" ]; then \
		printf '%s\n' '~/.bashrc and ~/.bashrc.old must be file paths' >&2; \
		exit 1; \
	fi; \
	case '$@' in \
		install) \
			if [ ! -L "$$rc" ] && [ -f "$$rc" ] && cmp -s "$$src" "$$rc"; then exit 0; fi; \
			cp "$$src" "$$stage/new" ;; \
		develop) \
			if [ -L "$$rc" ] && [ "$$(readlink "$$rc")" = "$$src" ]; then exit 0; fi; \
			ln -s "$$src" "$$stage/new" ;; \
	esac; \
	if [ -L "$$rc" ] || [ -f "$$rc" ]; then \
		cp -pP "$$rc" "$$stage/old"; \
		mv -f "$$stage/old" "$$backup"; \
	elif [ -e "$$rc" ]; then \
		printf '%s\n' '~/.bashrc must be a file or symlink' >&2; \
		exit 1; \
	fi; \
	mv -f "$$stage/new" "$$rc"


.PHONY: db
db: ; @cat -- EDITING.md
