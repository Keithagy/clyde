package cmd

import (
	"bufio"
	"fmt"
	"os"
	"strings"

	"github.com/keithagy/clyde/internal/database"
	"github.com/spf13/cobra"
)

var clearForceFlag bool

var clearCmd = &cobra.Command{
	Use:   "clear",
	Short: "Clear all todos and completed items (DANGEROUS)",
	Long: `Clear all todos and completed items from the database.

WARNING: This is a destructive operation that cannot be undone!
This will permanently delete:
- All current todos in your queue
- All completed todo history

Use with extreme caution.`,
	Example: `  clyde clear           # Interactive confirmation
  clyde clear --force   # Skip confirmation (dangerous!)`,
	RunE: func(cmd *cobra.Command, args []string) error {
		// Open database to check if there's anything to clear
		db, err := database.NewDB()
		if err != nil {
			return fmt.Errorf("failed to open database: %w", err)
		}
		defer db.Close()

		// Load current state to show what will be deleted
		deque, err := db.LoadDeque()
		if err != nil {
			return fmt.Errorf("failed to load todos: %w", err)
		}

		completedCount, err := db.GetCompletedCount()
		if err != nil {
			return fmt.Errorf("failed to get completed count: %w", err)
		}

		currentCount := len(deque.Items())
		totalCount := currentCount + completedCount

		if totalCount == 0 {
			fmt.Println("No todos or completed items to clear.")
			return nil
		}

		// Show what will be deleted
		fmt.Printf("⚠️  WARNING: This will permanently delete:\n")
		fmt.Printf("   • %d current todos\n", currentCount)
		fmt.Printf("   • %d completed items\n", completedCount)
		fmt.Printf("   • Total: %d items\n\n", totalCount)

		// Skip confirmation if --force flag is used
		if !clearForceFlag {
			if !confirmClear() {
				fmt.Println("Operation cancelled.")
				return nil
			}
		}

		// Perform the clear operation
		if err := db.ClearAll(); err != nil {
			return fmt.Errorf("failed to clear database: %w", err)
		}

		fmt.Printf("✅ Successfully cleared all todos and completed items (%d total items deleted)\n", totalCount)
		return nil
	},
}

func confirmClear() bool {
	reader := bufio.NewReader(os.Stdin)

	fmt.Print("Are you absolutely sure you want to delete everything? (yes/no): ")
	response, err := reader.ReadString('\n')
	if err != nil {
		return false
	}

	response = strings.TrimSpace(strings.ToLower(response))
	if response != "yes" {
		return false
	}

	fmt.Print("Type 'DELETE' to confirm: ")
	confirmation, err := reader.ReadString('\n')
	if err != nil {
		return false
	}

	confirmation = strings.TrimSpace(confirmation)
	return confirmation == "DELETE"
}

func init() {
	clearCmd.Flags().BoolVar(&clearForceFlag, "force", false, "Skip confirmation prompt (DANGEROUS)")
}
