if (!require("pacman")) install.packages("pacman")
pacman::p_load(shiny, dplyr, ggplot2, readr, DT)

utils::globalVariables(c(
    "Y0", "Y1", "ite", "treated_obs", "observed_outcome",
    "mean_obs", "treated_rand", "observed_rand"
))

# Generate or load customer data -----------------------------------------------
if (file.exists("customer_data.csv")) {
    customer_data <- read_csv("customer_data.csv")
} else {
    set.seed(20251109)
    n_customers <- 1000

    customer_data <- tibble(
        id = seq_len(n_customers),
        Y0 = round(rnorm(n_customers, mean = 60, sd = 12), 1),
        # Allow heterogeneous treatment effects around 8 points on average
        tau = rnorm(n_customers, mean = 8, sd = 3),
        Y1 = round(Y0 + tau, 1)
    ) %>%
        mutate(
            ite = round(Y1 - Y0, 1)
        )

    # Mimic an observational assignment: higher Y0 -> higher chance to see the ad
    scaled_probs <- (customer_data$Y0 - min(customer_data$Y0)) /
        (max(customer_data$Y0) - min(customer_data$Y0))
    obs_prob <- 0.25 + 0.65 * scaled_probs

    set.seed(202510)
    customer_data <- customer_data %>%
        mutate(
            treated_obs = rbinom(n(), size = 1, prob = obs_prob),
            observed_outcome = if_else(treated_obs == 1, Y1, Y0)
        ) %>%
        arrange(.data$id)

    write_csv(customer_data, "customer_data.csv")
}

# Shiny app ----------------------------------------------------------------------
ui <- fluidPage(
    titlePanel("Individual Treatment Effects of Google Ads"),
    tabsetPanel(
        tabPanel(
            title = "Treatment Effects",
            fluidRow(
                column(
                    width = 6,
                    plotOutput("ite_hist")
                ),
                column(
                    width = 6,
                    DTOutput("ite_table")
                )
            ),
            hr(),
            h4("Average Treatment Effect"),
            textOutput("ate_text")
        ),
        tabPanel(
            title = "Observed Assignment",
            fluidRow(
                column(
                    width = 6,
                    plotOutput("obs_assignment_plot")
                ),
                column(
                    width = 6,
                    DTOutput("obs_summary")
                )
            ),
            hr(),
            fluidRow(
                column(
                    width = 12,
                    h4("Simple Group Mean Comparison"),
                    textOutput("obs_diff_text"),
                    hr(),
                    DTOutput("obs_details")
                )
            )
        ),
        tabPanel(
            title = "Randomized Assignment",
            sidebarLayout(
                sidebarPanel(
                    numericInput(
                        inputId = "rand_seed",
                        label = "Set a seed for randomization",
                        value = 1,
                        min = 1,
                        step = 1
                    ),
                    actionButton(
                        inputId = "rerandomize",
                        label = "Randomize"
                    )
                ),
                mainPanel(
                    fluidRow(
                        column(
                            width = 6,
                            plotOutput("rand_assignment_plot")
                        ),
                        column(
                            width = 6,
                            DTOutput("rand_summary")
                        )
                    ),
                    hr(),
                    textOutput("rand_diff_text"),
                    hr(),
                    DTOutput("rand_details")
                )
            )
        )
    )
)

server <- function(input, output, session) {
    # Tab 1: potential outcomes and ITEs -------------------------------------------
    output$ite_hist <- renderPlot({
        ggplot(customer_data, aes(x = .data$ite)) +
            geom_histogram(fill = "steelblue", color = "white", bins = 15) +
            labs(
                x = "Individual Treatment Effect (Y1 - Y0)",
                y = "Count",
                title = "Distribution of Individual Treatment Effects"
            )
    })

    output$ite_table <- renderDT(
        customer_data %>%
            select(dplyr::all_of(c("id", "Y0", "Y1", "ite"))) %>%
            arrange(.data$id),
        options = list(lengthMenu = list(c(10, 50, 100, -1), c('10', '50', '100', 'All')))
    )

    output$ate_text <- renderText({
        paste0("ATE: ", round(mean(customer_data$ite), 2))
    })

    # Tab 2: observed assignment summary -----------------------------------------
    output$obs_assignment_plot <- renderPlot({
        ggplot(customer_data, aes(x = .data$Y0, y = .data$treated_obs)) +
            geom_jitter(height = 0.05, width = 0, alpha = 0.6, color = "darkred") +
            labs(
                x = "Potential Outcome without Ads (Y0)",
                y = "Observed Treatment (1 = saw ad)",
                title = "Customers with Higher Y0 More Likely to See the Ad"
            ) +
            scale_y_continuous(breaks = c(0, 1))
    })

    output$obs_summary <- renderDT({
        customer_data %>%
            group_by(.data$treated_obs) %>%
            summarise(
                n = n(),
                mean_observed = round(mean(.data$observed_outcome), 2),
                mean_Y0 = round(mean(.data$Y0), 2),
                mean_Y1 = round(mean(.data$Y1), 2)
            ) %>%
            rename(`treated_obs (1=yes)` = .data$treated_obs)
    })

    output$obs_details <- renderDT(
        customer_data %>%
            select(dplyr::all_of(c(
                "id", "Y0", "Y1", "ite", "treated_obs", "observed_outcome"
            ))),
        options = list(lengthMenu = list(c(10, 50, 100, -1), c('10', '50', '100', 'All')))
    )

    output$obs_diff_text <- renderText({
        diff_means <- customer_data %>%
            group_by(.data$treated_obs) %>%
            summarise(mean_obs = mean(.data$observed_outcome)) %>%
            summarise(diff = diff(.data$mean_obs)) %>%
            pull(diff)

        paste0("Observed mean difference (treated - control): ", round(diff_means, 2))
    })

    # Tab 3: randomized assignment ------------------------------------------------
    randomized_data <- eventReactive(input$rerandomize,
        {
            seed_to_use <- if (is.null(input$rand_seed) || is.na(input$rand_seed)) 1 else input$rand_seed
            set.seed(seed_to_use)

            assignment <- sample(c(0, 1), size = nrow(customer_data), replace = TRUE)

            customer_data %>%
                mutate(
                    treated_rand = assignment,
                    observed_rand = if_else(.data$treated_rand == 1, .data$Y1, .data$Y0)
                )
        },
        ignoreNULL = FALSE
    )

    output$rand_summary <- renderDT({
        randomized_data() %>%
            group_by(.data$treated_rand) %>%
            summarise(
                n = n(),
                mean_observed = round(mean(.data$observed_rand), 2),
                mean_Y0 = round(mean(.data$Y0), 2),
                mean_Y1 = round(mean(.data$Y1), 2)
            ) %>%
            rename(`treated_rand (1=yes)` = .data$treated_rand)
    })

    output$rand_diff_text <- renderText({
        rand_diff <- randomized_data() %>%
            group_by(.data$treated_rand) %>%
            summarise(mean_obs = mean(.data$observed_rand)) %>%
            summarise(diff = diff(.data$mean_obs)) %>%
            pull(diff)

        paste0("Randomized mean difference (treated - control): ", round(rand_diff, 2))
    })

    output$rand_assignment_plot <- renderPlot({
        ggplot(randomized_data(), aes(x = .data$Y0, y = .data$treated_rand)) +
            geom_jitter(height = 0.05, width = 0, alpha = 0.6, color = "darkblue") +
            labs(
                x = "Potential Outcome without Ads (Y0)",
                y = "Randomized Treatment (1 = saw ad)",
                title = "Randomized Exposure to the Ad"
            ) +
            scale_y_continuous(breaks = c(0, 1))
    })

    output$rand_details <- renderDT(
        randomized_data() %>%
            select(dplyr::all_of(c(
                "id", "Y0", "Y1", "ite", "treated_rand", "observed_rand"
            ))),
        options = list(lengthMenu = list(c(10, 50, 100, -1), c('10', '50', '100', 'All')))
    )
}

shinyApp(ui, server)
