#!/bin/bash

# get params from command line arguments
top=10
task=""
dir=""
min_citations=0
year=""

die() {
  echo "$1" >&2
  exit 1
}

get_rows() {
  find "$dir" -type f -iname "*.csv" -print0 |
        xargs -0 awk ' FNR > 1 '
}

get_filtered_rows() {
  get_rows | awk -F',' -v year="$year" -v min="$min_citations" \
    '(year == "" || $3 == year) && $4 >= min'
}

format_counts() {
  awk '{ count = $1; $1 = ""; print substr($0, 2) " - " count }'
}

while [[ $# -gt 0 ]] 
do
  if [[ $# -lt 2 || "$2" == --* ]]; then
    die "Missing value for parameter $1"
  fi

  case $1 in
    --top) top=$2 ;;
    --task) task=$2 ;;
    --dir)  dir=$2  ;;
    --min-citations) min_citations=$2 ;;
    --year) year=$2 ;;

    *) die "Unknown parameter: $1" ;;
  esac
  shift 2
done  


[[ -n "$dir" ]] || die "Dir parameter is required"
[[ -d "$dir" ]] || die "Dir must be a valid directory"
[[ $top =~ ^[0-9]+$ ]] || die "Top parameter must be a number"
[[ $min_citations =~ ^[0-9]+$ ]] || die "Min citations parameter must be a number"
[[ -z $year || $year =~ ^[0-9]{4}$ ]] || die "Year parameter must be a 4-digit year"
[[ -n "$task" ]] || die "Task parameter is required"
case $task in 
  basic)
  echo "Files: $(find "$dir" -type f -iname "*.csv" | wc -l)"
  echo "Publications: $(get_rows | cut -d',' -f1 | sort -u | wc -l )"
  echo "Journals:"
  get_rows | cut -d',' -f5 | sort -u
  ;;
  authors)
  echo "Authors (publications):"
  get_rows | cut -d',' -f1,2 | sort -u | cut -d',' -f2 | sort | uniq -c | sort -rn | head -n "$top" |
    format_counts

  echo "Authors (citations):"
  get_rows | cut -d',' -f1,2,4 | sort -u |
    awk -F',' '{ sum[$2] += $3 } END { for (a in sum) print sum[a] "," a }' |
    sort -t',' -k1,1nr | head -n "$top" | awk -F',' '{ print $2 " - " $1 }'

  echo "Years:"
  get_rows | cut -d',' -f1,3 | sort -u | cut -d',' -f2 | sort | uniq -c | format_counts
  ;;
  keywords)
  echo "Records: $(get_filtered_rows | wc -l)"
  echo "Keywords:"
  get_filtered_rows | cut -d',' -f6 | sort | uniq -c | sort -rn | head -n 3 | format_counts
  echo "Journals:"
  get_filtered_rows | cut -d',' -f5 | sort | uniq -c | sort -rn | head -n 3 | format_counts
  ;;
  *)
    die "Unknown task: $task"
  ;;
esac

