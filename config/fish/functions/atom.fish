function atom --description "ATOM workstation CLI"

    switch "$argv[1]"

        case create

            if test (count $argv) -ne 1
                echo "Usage: atom create"
                return 1
            end

            # Initialize project and capture its absolute path.
            set -l project_path (
                python3 ~/projects/atom-workstation/cli/create_project.py
            )

            set -l create_status $status

            if test $create_status -ne 0
                return $create_status
            end

            if not test -d "$project_path"
                echo "ATOM | Project path unavailable."
                return 1
            end

            # Navigate into the newly created project.
            cd "$project_path"; or return 1

        case motive

            # Delegate motive management to Python.
            python3 ~/projects/atom-workstation/cli/motive.py $argv[2..-1]
            return $status

        case view

            # Validate input.
            if test (count $argv) -ne 2
                echo "Usage: atom view <file-or-directory>"
                return 1
            end

            set -l target "$argv[2]"

            if not test -e "$target"
                echo "Path not found: $target"
                return 1
            end

            # Resolve absolute path.
            set target (realpath "$target")

            # Render Markdown and Quarto documents.
            if test -f "$target"; and string match -ri '\.(md|qmd)$' "$target" >/dev/null

                set -l source_dir (dirname "$target")

                # Identify Git project root.
                set -l project_root (git -C "$source_dir" rev-parse --show-toplevel 2>/dev/null)

                if test -z "$project_root"
                    set project_root "$source_dir"
                end

                # Preserve relative directory structure.
                set -l relative_path (realpath --relative-to="$project_root" "$target")
                set -l relative_html (string replace -r '\.[^.]+$' '.html' "$relative_path")

                set -l output "$project_root/html_render/$relative_html"

                # Temporary render alongside source.
                set -l render_name (string replace -r '\.[^.]+$' '.atom-render.html' (basename "$target"))
                set -l rendered "$source_dir/$render_name"

                if test -e "$rendered"
                    echo "ATOM | Temporary render path already exists: $rendered"
                    return 1
                end

                mkdir -p (dirname "$output"); or return 1

                echo "ATOM | Rendering $relative_path"

                pushd "$source_dir" >/dev/null; or return 1

                quarto render (basename "$target") \
                    --to html \
                    --output "$render_name" \
                    -M theme:darkly \
                    -M toc:true \
                    -M embed-resources:true

                set -l render_status $status
                popd >/dev/null

                if test $render_status -ne 0
                    echo "ATOM | Rendering failed."
                    return 1
                end

                if not test -f "$rendered"
                    echo "ATOM | Rendered file not found: $rendered"
                    return 1
                end

                mv -f -- "$rendered" "$output"; or return 1

                echo "ATOM | Saved $output"

                set target "$output"

            end

            # Open using the associated Windows application.
            explorer.exe (wslpath -aw "$target")

        case clean

            echo "ATOM system cleanup is not implemented yet."

        case '*'

            echo "ATOM | Workstation CLI"
            echo ""
            echo "  atom create           Initialize a new project"
            echo "  atom motive           Display current motive"
            echo "  atom motive history   Display motive history"
            echo "  atom motive update    Revise project motive"
            echo "  atom view <path>      Render or open a file"
            echo "  atom clean            System cache cleanup"

    end
end
