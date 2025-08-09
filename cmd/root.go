package cmd

import (
	"github.com/spf13/cobra"
)

var rootCmd = &cobra.Command{
	Use:   "clyde",
	Short: "A simple CLI for managing todos in a deque",
	Long: `Clyde is a minimalist todo manager that organizes tasks in a deque structure.
You can add items to the front (next) or back (later) of the queue, mark them as done,
and view your current todo list.`,
	Example: `  clyde next "take care of alerting task"
  clyde later "fix up gateway return types"
  clyde done
  clyde show`,
}

// Execute runs the root command
func Execute() error {
	return rootCmd.Execute()
}

func init() {
	// Add subcommands
	rootCmd.AddCommand(nextCmd)
	rootCmd.AddCommand(laterCmd)
	rootCmd.AddCommand(doneCmd)
	rootCmd.AddCommand(showCmd)
	rootCmd.AddCommand(clearCmd)
}
