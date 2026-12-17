# Independent companion implementation of the reported SAS logistic models.
# Run: Rscript R/replicate.R data/nhanes.samp.adult.500.csv
args <- commandArgs(trailingOnly = TRUE)
path <- if (length(args)) args[1] else "data/nhanes.samp.adult.500.csv"
d <- read.csv(path, na.strings = c("", "NA", "N/A", "."), stringsAsFactors = FALSE)
required <- c("Diabetes","BMI","Age","Gender","Education","HHIncomeMid","PhysActive")
stopifnot(all(required %in% names(d)), nrow(d) == 500)
yesno <- function(x) {
  y <- tolower(trimws(x))
  ifelse(y == "yes", 1L, ifelse(y == "no", 0L, NA_integer_))
}
bmi <- suppressWarnings(as.numeric(d$BMI))
income <- suppressWarnings(as.numeric(d$HHIncomeMid))
education <- trimws(d$Education)
education[is.na(education) | toupper(education) %in% c("NA", "N/A", ".", "")] <- NA
a <- data.frame(diabetes=yesno(d$Diabetes),
                obesity=as.integer(bmi >= 30),
                age=suppressWarnings(as.numeric(d$Age)),
                gender=factor(tolower(trimws(d$Gender))),
                education=factor(education),
                inactive=1L-yesno(d$PhysActive),
                low_income=as.integer(income < 35000))
a$gender <- relevel(a$gender, "female")
a$education <- relevel(a$education, "8th Grade")
available <- a[complete.cases(a[c("diabetes","obesity")]),]
cc <- a[complete.cases(a),]
stopifnot(nrow(available)==497, nrow(cc)==454,
          sum(a$diabetes,na.rm=TRUE)==57, sum(cc$diabetes)==53)
print(with(available, table(obesity, diabetes)))
print(chisq.test(with(available, table(obesity, diabetes)), correct=FALSE))
m_available <- glm(diabetes ~ obesity, data=available, family=binomial())
m_matched <- glm(diabetes ~ obesity, data=cc, family=binomial())
m_adjusted <- glm(diabetes ~ obesity+age+gender+education+inactive+low_income,
                  data=cc,family=binomial())
m_interaction <- update(m_adjusted, . ~ . + obesity:age)
or <- function(model) {
  b <- coef(model); se <- sqrt(diag(vcov(model)))
  data.frame(estimate=exp(b), lower=exp(b-1.96*se), upper=exp(b+1.96*se),
             p=2*pnorm(-abs(b/se)))
}
print(or(m_available)); print(or(m_matched)); print(or(m_adjusted))
print(anova(m_adjusted,m_interaction,test="LRT"))
p <- predict(m_adjusted,type="response")
# Mann-Whitney rank formulation, with averaged ranks for ties.
n1 <- sum(cc$diabetes==1); n0 <- sum(cc$diabetes==0)
auc <- (sum(rank(p)[cc$diabetes==1])-n1*(n1+1)/2)/(n1*n0)
cat("Apparent AUC:", auc,"\n")
stopifnot(abs(exp(coef(m_adjusted)["obesity"])-2.928)<.005,
          abs(auc-.813)<.005)
