# fish completion of yoi

function __yoi_published
    # "set" takes a pattern without a match, before the first refresh
    set -l lists /var/cache/yoi/Packages*
    string match -rv '\\.' $lists | xargs -r cat | string replace -rf '^CPV: [^/]*/(.*?)-[0-9][^-]*(-r[0-9]+)?$' '$1' | sort -u
end

function __yoi_installed
    string replace -rf '^/var/db/pkg/[^/]*/(.*?)-[0-9][^-]*(-r[0-9]+)?$' '$1' /var/db/pkg/*/* | sort -u
end

function __yoi_sets
    string replace -r '.*/' @ /usr/share/yoicore/repo/sets/*
end

set -l cmds update install remove search info list files owner configure check unneeded hold unhold rollback clean refresh help
complete -c yoi -f
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a update -d 'Update every package'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a install -d 'Install packages'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a remove -d 'Remove packages'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a search -d 'Find packages by name or description'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a info -d 'Show a package'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a list -d 'List installed packages'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a files -d 'List the files of an installed package'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a owner -d 'Tell which package a file is from'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a configure -d 'Do the first setup of a package'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a check -d 'Look for missing or damaged files'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a unneeded -d 'List packages that nothing needs any more'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a hold -d 'Keep packages at their version'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a unhold -d 'Let packages be updated again'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a rollback -d 'Go back to the system before an update'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a clean -d 'Delete the downloaded packages'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a refresh -d 'Only download the package list'
complete -c yoi -n "not __fish_seen_subcommand_from $cmds" -a help -d 'Show the help'
complete -c yoi -n '__fish_seen_subcommand_from install info' -a '(__yoi_published)'
complete -c yoi -n '__fish_seen_subcommand_from install remove' -a '(__yoi_sets)'
complete -c yoi -n '__fish_seen_subcommand_from remove files check hold' -a '(__yoi_installed)'
complete -c yoi -n '__fish_seen_subcommand_from unhold' -a '(yoi hold 2>/dev/null)'
complete -c yoi -n '__fish_seen_subcommand_from configure' -a 'mariadb postgresql waydroid'
complete -c yoi -n '__fish_seen_subcommand_from owner' -F
complete -c yoi -l root -x -a '(__fish_complete_directories)' -d 'Work on another system'
complete -c yoi -s y -l yes -d 'Do not ask for confirmation'
complete -c yoi -l dry-run -d 'Show what would be done, change nothing'
complete -c yoi -l download-only -d 'Download, change nothing'
complete -c yoi -l unneeded -d 'Also remove what only these packages needed'
complete -c yoi -l reinstall -d 'Install again packages that are up to date'
complete -c yoi -l force -d 'Remove even if other packages need it'
complete -c yoi -l jobs -x -d 'Parallel downloads'
complete -c yoi -l unverified -d 'Do not check signatures'
complete -c yoi -l no-scripts -d 'Do not run package install scripts'
complete -c yoi -l time -d 'Print how long the command took'
complete -c yoi -s h -l help -d 'Show the help'
complete -c yoi -l version -d 'Show the version'
