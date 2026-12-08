declare @Input varchar(max) =
'47|53
97|13
97|61
97|47
75|29
61|13
75|53
29|13
97|29
53|29
61|53
97|53
61|29
47|13
75|47
97|75
47|61
75|61
47|29
75|13
53|13

75,47,61,53,29
97,61,53,29,13
75,29,13
75,97,47,61,53
61,13,29
97,13,75,29,47'

drop table if exists #Updates
drop table if exists #Orders
drop table if exists #Results

;with i as
	(select r.ordinal RowID, r.[value] Val, max(Mid) over() Mid
		from string_split(replace(@Input, char(10), ''), char(13), 1) r
			cross apply (select iif(r.[value] = '', r.ordinal, 0) Mid) m
	)
select ParseName(v1, 2) X, ParseName(v1, 1) Y
into #Orders
from i
	cross apply (select replace(Val, '|', '.') v1) v
where RowID < Mid

;with i as
	(select r.ordinal RowID, r.[value] Val, max(Mid) over() Mid
		from string_split(replace(@Input, char(10), ''), char(13), 1) r
			cross apply (select iif(r.[value] = '', r.ordinal, 0) Mid) m
	)
select RowID, Val
into #Updates
from i
where RowID > Mid

;with i as
	(select *, row_number() over(partition by RowID order by ordinal) rn1, row_number() over(partition by RowID order by ordinal desc) rn2
		from #Updates
			cross apply string_split(Val, ',', 1)
		where RowID not in (select RowID
							from #Updates u
								cross join #Orders
								cross apply (select charindex(',' + X + ',', ',' + Val + ',', 1) xi
													, charindex(',' + Y + ',', ',' + Val + ',', 1) yi
												) i
							where xi > yi
								and yi > 0
							)
	)
select sum(cast([value] as int)) Answer1
from i
where rn1 = rn2
option (maxrecursion 32767)

;with i as
	(select distinct RowID, Val Orig, cast(',' as varchar(max)) Trgt
		from #Updates u
			cross join #Orders
			cross apply (select charindex(',' + X + ',', ',' + Val + ',', 1) xi
								, charindex(',' + Y + ',', ',' + Val + ',', 1) yi
							) i
		where xi > yi
			and yi > 0
	)
	, rec as
	(select RowID, Orig, Trgt, 0 lvl
		from i
		union all
		select RowID, cast(NewOrig as varchar(max)), cast(Trgt + NewNums + ',' as varchar(max)) Trgt, lvl + 1
		from rec
			cross apply (select replace(replace((select [value] v
										from openjson('[' + Orig + ']')
										where not exists (select *
															from #Orders
															where Y = [value]
																and ',' + Orig + ',' like '%,' + X + ',%'
														)
										and [value] not in (select t.[value]
															from openjson('[' + trim(',' from Trgt) + ']') t
															)
										for json path, without_array_wrapper
									), '{"v":"', ''), '"}', '') NewNums
							) j
			cross apply (select replace(replace((select [value] v
										from openjson('[' + Orig + ']')
										where [value] not in (select t.[value]
																from openjson('[' + trim(',' from NewNums) + ']') t
																)
										for json path, without_array_wrapper
									), '{"v":"', ''), '"}', '') NewOrig
						) o
		where Orig is not null
	)
select RowID, trim(',' from Trgt) Val
into #Results
from rec
where Orig is null
option (maxrecursion 32767)

;with i as
	(select [value], row_number() over(partition by RowID order by ordinal) rn1, row_number() over(partition by RowID order by ordinal desc) rn2
		from #Results
			cross apply string_split(Val, ',', 1) s
	)
select sum(cast([value] as int)) Answer2
from i
where rn1 = rn2