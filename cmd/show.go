package cmd

import (
	"fmt"

	"github.com/keithagy/clyde/internal/database"
	"github.com/spf13/cobra"
)

var showCmd = &cobra.Command{
	Use:     "show",
	Short:   "Display all current todos",
	Long:    `Display all current todos in deque order (front to back).`,
	Example: `  clyde show`,
	RunE: func(cmd *cobra.Command, args []string) error {
		// Open database
		db, err := database.NewDB()
		if err != nil {
			return fmt.Errorf("failed to open database: %w", err)
		}
		defer db.Close()

		// Load current deque
		deque, err := db.LoadDeque()
		if err != nil {
			return fmt.Errorf("failed to load todos: %w", err)
		}

		// Check if empty
		if deque.IsEmpty() {
			fmt.Println("No todos found. Add some with 'clyde next' or 'clyde later'!")
			return nil
		}

		// Display todos
		fmt.Printf("Current todos (%d):\n\n", len(deque.Items()))
		for i, todo := range deque.Items() {
			fmt.Printf("%d. %s\n", i+1, todo.Text)
		}

		return nil
	},
}
