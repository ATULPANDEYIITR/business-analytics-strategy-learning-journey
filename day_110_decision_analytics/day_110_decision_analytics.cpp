// Day 110: expected monetary value and risk-adjusted comparison.
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <string>
#include <vector>
int main() {
    const std::vector<double> p{0.25,0.50,0.25};
    const std::vector<std::string> names{"Conservative","Balanced","Aggressive"};
    const std::vector<std::vector<double>> payoff{{80,100,110},{20,110,170},{-80,120,260}};
    if (std::abs(std::accumulate(p.begin(),p.end(),0.0)-1.0)>1e-9) return 1;
    const double riskAversion=0.25;
    double best=-std::numeric_limits<double>::infinity(); int bestIndex=-1;
    std::cout<<std::fixed<<std::setprecision(2)<<"DECISION ANALYTICS | Expected payoff comparison\n";
    for (std::size_t j=0;j<payoff.size();++j) {
        if (payoff[j].size()!=p.size()) return 1;
        double emv=0, variance=0;
        for (std::size_t i=0;i<p.size();++i) emv+=p[i]*payoff[j][i];
        for (std::size_t i=0;i<p.size();++i) variance+=p[i]*std::pow(payoff[j][i]-emv,2);
        double sd=std::sqrt(variance), adjusted=emv-riskAversion*sd;
        std::cout<<names[j]<<": EMV="<<emv<<" | SD="<<sd<<" | adjusted="<<adjusted<<"\n";
        if (adjusted>best) {best=adjusted;bestIndex=static_cast<int>(j);}
    }
    std::cout<<"Preferred under the stated risk preference: "<<names[bestIndex]<<"\n";
}
