package tui

import (
	"fmt"
	"io"
	"strings"

	"github.com/charmbracelet/bubbles/list"
	"github.com/charmbracelet/bubbles/textinput"
	tea "github.com/charmbracelet/bubbletea"
	"github.com/charmbracelet/lipgloss"
	"github.com/keithagy/clyde/internal/models"
)

var (
	titleStyle        = lipgloss.NewStyle().MarginLeft(2)
	itemStyle         = lipgloss.NewStyle().PaddingLeft(4)
	selectedItemStyle = lipgloss.NewStyle().PaddingLeft(2).Foreground(lipgloss.Color("170"))
	paginationStyle   = list.DefaultStyles().PaginationStyle.PaddingLeft(4)
	helpStyle         = list.DefaultStyles().HelpStyle.PaddingLeft(4).PaddingBottom(1)
	quitTextStyle     = lipgloss.NewStyle().Margin(1, 0, 2, 4)
)

type item struct {
	todo *models.Todo
}

func (i item) FilterValue() string { return i.todo.Text }

type itemDelegate struct{}

func (d itemDelegate) Height() int                             { return 1 }
func (d itemDelegate) Spacing() int                            { return 0 }
func (d itemDelegate) Update(_ tea.Msg, _ *list.Model) tea.Cmd { return nil }
func (d itemDelegate) Render(w io.Writer, m list.Model, index int, listItem list.Item) {
	i, ok := listItem.(item)
	if !ok {
		return
	}

	str := fmt.Sprintf("%d. %s", index+1, i.todo.Text)

	fn := itemStyle.Render
	if index == m.Index() {
		fn = func(s ...string) string {
			return selectedItemStyle.Render("→ " + strings.Join(s, " "))
		}
	}

	fmt.Fprint(w, fn(str))
}

type model struct {
	list        list.Model
	choice      *models.Todo
	quitting    bool
	filterInput textinput.Model
	filtering   bool
	allItems    []list.Item
}

func (m model) Init() tea.Cmd {
	return textinput.Blink
}

func (m model) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case tea.WindowSizeMsg:
		m.list.SetWidth(msg.Width)
		return m, nil

	case tea.KeyMsg:
		switch keypress := msg.String(); keypress {
		case "ctrl+c", "q":
			m.quitting = true
			return m, tea.Quit

		case "/":
			if !m.filtering {
				m.filtering = true
				m.filterInput.Focus()
				return m, textinput.Blink
			}

		case "esc":
			if m.filtering {
				m.filtering = false
				m.filterInput.Blur()
				m.filterInput.SetValue("")
				m.applyFilter("")
				return m, nil
			}
			m.quitting = true
			return m, tea.Quit

		case "enter":
			if m.filtering {
				m.filtering = false
				m.filterInput.Blur()
				return m, nil
			}

			i, ok := m.list.SelectedItem().(item)
			if ok {
				m.choice = i.todo
			}
			return m, tea.Quit

		default:
			if m.filtering {
				var cmd tea.Cmd
				m.filterInput, cmd = m.filterInput.Update(msg)
				m.applyFilter(m.filterInput.Value())
				return m, cmd
			}
		}
	}

	if !m.filtering {
		var cmd tea.Cmd
		m.list, cmd = m.list.Update(msg)
		return m, cmd
	}

	return m, nil
}

func (m *model) applyFilter(filter string) {
	if filter == "" {
		m.list.SetItems(m.allItems)
		return
	}

	var filtered []list.Item
	for _, item := range m.allItems {
		if strings.Contains(strings.ToLower(item.FilterValue()), strings.ToLower(filter)) {
			filtered = append(filtered, item)
		}
	}
	m.list.SetItems(filtered)
}

func (m model) View() string {
	if m.choice != nil {
		return quitTextStyle.Render(fmt.Sprintf("Marking as done: %s", m.choice.Text))
	}
	if m.quitting {
		return quitTextStyle.Render("Cancelled.")
	}

	var filterView string
	if m.filtering {
		filterView = fmt.Sprintf("\nFilter: %s", m.filterInput.View())
	}

	return "\n" + m.list.View() + filterView
}

// NewDoneUI creates a new TUI for selecting todos to mark as done
func NewDoneUI(todos []*models.Todo) *model {
	items := make([]list.Item, len(todos))
	for i, todo := range todos {
		items[i] = item{todo: todo}
	}

	const defaultWidth = 80
	const listHeight = 14

	l := list.New(items, itemDelegate{}, defaultWidth, listHeight)
	l.Title = "Select todo to mark as done"
	l.SetShowStatusBar(false)
	l.SetFilteringEnabled(false)
	l.Styles.Title = titleStyle
	l.Styles.PaginationStyle = paginationStyle
	l.Styles.HelpStyle = helpStyle

	// Create filter input
	filterInput := textinput.New()
	filterInput.Placeholder = "Type to filter..."
	filterInput.CharLimit = 50

	return &model{
		list:        l,
		allItems:    items,
		filterInput: filterInput,
	}
}

// RunDoneUI runs the TUI and returns the selected todo
func RunDoneUI(todos []*models.Todo) (*models.Todo, error) {
	if len(todos) == 0 {
		return nil, fmt.Errorf("no todos to mark as done")
	}

	m := NewDoneUI(todos)
	p := tea.NewProgram(m)

	finalModel, err := p.Run()
	if err != nil {
		return nil, fmt.Errorf("error running TUI: %w", err)
	}

	result := finalModel.(model)
	return result.choice, nil

}
