# Causal Inference Teaching Demo

This repository contains a Shiny web application designed to demonstrate fundamental concepts in causal inference. The app provides an interactive way to understand potential outcomes, treatment effects, selection bias in observational data, and the role of randomization in obtaining unbiased causal estimates.

## Core Concepts Illustrated

1.  **Potential Outcomes**: The app starts by simulating a dataset with two potential outcomes for each individual (customer):
    *   `Y0`: The outcome if the customer is not shown an ad (control).
    *   `Y1`: The outcome if the customer is shown an ad (treatment).

2.  **Individual Treatment Effect (ITE)**: The causal effect of the ad for a single individual, calculated as `ITE = Y1 - Y0`. The app shows that this effect can vary across individuals.

3.  **Average Treatment Effect (ATE)**: The average of the individual treatment effects across the entire population. This is the primary causal quantity of interest.

4.  **Selection Bias**: The app demonstrates what happens in an observational setting where the treatment (seeing an ad) is not assigned randomly. In this demo, customers who are already likely to have a good outcome (`Y0`) are also more likely to be targeted with ads. This introduces selection bias, and a simple comparison of group means between the treated and control groups will yield a biased estimate of the ATE.

5.  **Randomization**: The app shows how a Randomized Controlled Trial (RCT) solves the problem of selection bias. By randomly assigning customers to see the ad or not, we can get an unbiased estimate of the Average Treatment Effect.

## How to Run the App

To run this Shiny application, you need to have R and RStudio installed.

1.  **Clone or download this repository.**

2.  **Install the required R packages** by running the following command in your R console:
    ```r
    install.packages(c("shiny", "dplyr", "ggplot2", "readr"))
    ```

3.  **Open the `app.R` file in RStudio.**

4.  **Click the "Run App" button** at the top of the RStudio editor. The first time you run the app, it will generate a `customer_data.csv` file in the project folder. Subsequent runs will load the data from this file.

## Exploring the App

The application has three tabs, each designed to illustrate a different concept.

### Tab 1: Treatment Effects

This tab introduces the foundational concepts of potential outcomes and treatment effects before any treatment is assigned.

*   **Distribution of Individual Treatment Effects**: A histogram shows the variation in the causal effect of the ad across all customers.
*   **Potential Outcomes Data**: A table displays the `id`, potential outcomes (`Y0` and `Y1`), and the `ite` for each customer.
*   **Average Treatment Effect (ATE)**: The true ATE for the simulated population is displayed. This is the "God's-eye view" of the true causal effect we are trying to estimate.

### Tab 2: Observed Assignment

This tab simulates a realistic but flawed observational study.

*   **Assignment Plot**: A plot shows that customers with higher potential outcomes without ads (`Y0`) are more likely to be assigned to the treatment group (they see the ad).
*   **Summary Statistics**: A table shows summary statistics for the control and treated groups. You will notice that the `mean_Y0` is different between the two groups, which is the source of the selection bias.
*   **Simple Group Mean Comparison**: The app calculates the difference in the average observed outcomes between the treated and control groups. This estimate is significantly different from the true ATE calculated in the first tab, demonstrating how selection bias can lead to incorrect conclusions.

### Tab 3: Randomized Assignment

This tab demonstrates the power of randomization.

*   **Randomize Button**: You can re-run the randomization process with different seeds to see how the results vary from one experiment to another.
*   **Assignment Plot**: The plot shows that the treatment assignment is now independent of the potential outcome `Y0`.
*   **Randomized Mean Difference**: The app calculates the difference in means between the treated and control groups under randomization. You will notice that this estimate is very close to the true ATE, and it fluctuates around the true ATE if you re-randomize. This illustrates that randomization provides an unbiased estimate of the causal effect.
