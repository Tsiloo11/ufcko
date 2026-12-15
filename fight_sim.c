#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <math.h>

#define CHECK(cond) do { \
    if (!(cond)) { \
        fprintf(stderr, "Test failed at line %d: %s\n", __LINE__, #cond); \
        exit(1); \
    } \
} while (0)

static int parse_number(const char *text, double *out) {
    if (!text || *text == '\0' || isspace((unsigned char)*text)) {
        return 0;
    }

    const char *p = text;
    if (*p == '+' || *p == '-') {
        p++;
    }
    if (p[0] == '0' && (p[1] == 'x' || p[1] == 'X')) {
        return 0;
    }

    char *end;
    *out = strtod(text, &end);
    return end != text && *end == '\0' && isfinite(*out);
}

double calculate_ko_probability(double power, double chin, int round_num) {
    double effective_power = power * pow(0.94, round_num - 1);
    double effective_chin = chin * pow(0.96, round_num - 1);

    double differential = (effective_power - effective_chin) / 14.0;
    double ko_prob = 100.0 / (1.0 + exp(-differential));

    if (ko_prob < 1.0) ko_prob = 1.0;
    if (ko_prob > 99.0) ko_prob = 99.0;

    return round(ko_prob * 10.0) / 10.0;
}

const char* get_fight_verdict(double ko_prob) {
    if (ko_prob >= 75.0) return "HIGH KO/TKO FINISH";
    if (ko_prob >= 50.0) return "TKO LIKELY";
    if (ko_prob >= 30.0) return "DECISION / GRAPPLE HEAVY";
    return "UPSET / CHIN HOLDS";
}

void run_unit_tests(void) {
    double t1 = calculate_ko_probability(95.0, 50.0, 1);
    CHECK(fabs(t1 - 96.1) < 0.2);
    CHECK(strcmp(get_fight_verdict(t1), "HIGH KO/TKO FINISH") == 0);

    double t2 = calculate_ko_probability(75.0, 75.0, 1);
    CHECK(fabs(t2 - 50.0) < 0.1);
    CHECK(strcmp(get_fight_verdict(t2), "TKO LIKELY") == 0);

    double t3 = calculate_ko_probability(68.0, 75.0, 1);
    CHECK(fabs(t3 - 37.8) < 0.1);
    CHECK(strcmp(get_fight_verdict(t3), "DECISION / GRAPPLE HEAVY") == 0);

    double t4 = calculate_ko_probability(100.0, 10.0, 1);
    CHECK(fabs(t4 - 99.0) < 0.01);
    CHECK(strcmp(get_fight_verdict(t4), "HIGH KO/TKO FINISH") == 0);

    double t5 = calculate_ko_probability(10.0, 100.0, 1);
    CHECK(fabs(t5 - 1.0) < 0.01);
    CHECK(strcmp(get_fight_verdict(t5), "UPSET / CHIN HOLDS") == 0);

    double r1 = calculate_ko_probability(90.0, 70.0, 1);
    double r5 = calculate_ko_probability(90.0, 70.0, 5);
    CHECK(r5 < r1);

    double parsed = 0.0;
    CHECK(parse_number("85.5", &parsed) == 1 && fabs(parsed - 85.5) < 0.001);
    CHECK(parse_number("not_a_number", &parsed) == 0);
    CHECK(parse_number("NaN", &parsed) == 0);
    CHECK(parse_number("inf", &parsed) == 0);
    CHECK(parse_number(" 85.5", &parsed) == 0);
    CHECK(parse_number("0x10", &parsed) == 0);
    CHECK(parse_number("+0x10", &parsed) == 0);
    CHECK(parse_number("-0x10", &parsed) == 0);

    printf("All 7 C unit tests passed successfully!\n");
}

int main(int argc, char *argv[]) {
    if (argc == 2 && strcmp(argv[1], "--test") == 0) {
        run_unit_tests();
        return 0;
    }

    double power, chin, round_d;

    if (argc == 4) {
        if (!parse_number(argv[1], &power) ||
            !parse_number(argv[2], &chin) ||
            !parse_number(argv[3], &round_d)) {
            fprintf(stderr, "Error: power, chin, and round must be valid numbers.\n");
            return 1;
        }
    } else {
        fprintf(stderr, "Usage: %s <power 1-100> <chin 1-100> <round 1-5>\n", argv[0]);
        return 1;
    }

    if (power < 1.0 || power > 100.0 || chin < 1.0 || chin > 100.0) {
        fprintf(stderr, "Error: power and chin must be between 1 and 100.\n");
        return 2;
    }
    if (round_d < 1.0 || round_d > 5.0 || round_d != floor(round_d)) {
        fprintf(stderr, "Error: round must be a whole number between 1 and 5.\n");
        return 2;
    }

    int round_num = (int)round_d;
    double ko_prob = calculate_ko_probability(power, chin, round_num);
    const char *verdict = get_fight_verdict(ko_prob);

    printf("Power: %g | Chin: %g | Round: %d -> KO Chance: %.1f%% (%s)\n",
           power, chin, round_num, ko_prob, verdict);
    return 0;
}